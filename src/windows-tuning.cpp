#include "optimizer.h"

#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QSettings>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace {
const auto removalSetting = QStringLiteral("maximum/optionalStoreApps");

const QVariantMap &maximumPlaybook()
{
    static const QVariantMap manifest = [] {
        QFile file(QStringLiteral(":/playbooks/phantom-maximum.json"));
        if (!file.open(QIODevice::ReadOnly))
            return QVariantMap{};
        return QJsonDocument::fromJson(file.readAll()).toVariant().toMap();
    }();
    return manifest;
}
}

QVariantList Optimizer::maximumStoreApps() const
{
    return maximumPlaybook().value(QStringLiteral("optionalStoreApps")).toList();
}

QStringList Optimizer::maximumRemovalSelection() const
{
    const auto saved = QSettings().value(removalSetting).toStringList();
    QStringList selected;
    for (const auto &app : maximumStoreApps()) {
        const auto package = app.toMap().value(QStringLiteral("id")).toString();
        if (!package.isEmpty() && saved.contains(package))
            selected.append(package);
    }
    return selected;
}

void Optimizer::setMaximumAppRemoval(const QString &package, bool enabled)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || (enabled && !requireLicense()))
        return;
    auto selected = maximumRemovalSelection();
    for (const auto &app : maximumStoreApps()) {
        if (app.toMap().value(QStringLiteral("id")).toString() != package)
            continue;
        if (enabled && !selected.contains(package))
            selected.append(package);
        if (!enabled)
            selected.removeAll(package);
        QSettings settings;
        settings.setValue(removalSetting, selected);
        settings.sync();
        if (settings.status() != QSettings::NoError)
            setStatus(QStringLiteral("Windows could not save the app removal selection."));
        emit maximumRemovalChanged();
        return;
    }
}

void Optimizer::refreshTuning()
{
    runWindowsTask(QStringLiteral("state"));
}

void Optimizer::setTuning(const QString &id, bool enabled)
{
    static const QStringList supported{"telemetry", "background", "storage", "gpu", "hypervisor",
                                       "capture", "transparency", "suggestions", "gameMode"};
    if (m_user.isEmpty() || !windows() || windowsBusy() || !supported.contains(id) || !requireLicense())
        return;

    runWindowsTask(QStringLiteral("set"),
                   {{QStringLiteral("id"), id}, {QStringLiteral("enabled"), enabled}});
}

void Optimizer::setGraphicsTarget(const QUrl &url)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || !url.isLocalFile())
        return;

    const QFileInfo file(url.toLocalFile());
    if (!file.isFile() || file.suffix().compare(QStringLiteral("exe"), Qt::CaseInsensitive) != 0) {
        setStatus(QStringLiteral("Choose an existing .exe file."));
        return;
    }
    m_graphicsTarget = QDir::toNativeSeparators(file.absoluteFilePath());
    QSettings().setValue(QStringLiteral("tuning/graphicsTarget"), m_graphicsTarget);
    m_tuning.remove(QStringLiteral("gpu"));
    refreshTuning();
}

void Optimizer::refreshInstalledApps()
{
    runWindowsTask(QStringLiteral("apps"));
}

void Optimizer::removeApps(const QStringList &packages)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || packages.isEmpty() || !requireLicense())
        return;

    QStringList selected;
    for (const auto &package : packages) {
        for (const auto &app : m_installedApps) {
            if (package == app.toMap().value(QStringLiteral("id")).toString()
                && app.toMap().value(QStringLiteral("removable")).toBool() && !selected.contains(package)) {
                selected.append(package);
                break;
            }
        }
    }
    if (selected.isEmpty()) {
        setStatus(QStringLiteral("Refresh the list and select apps to remove."));
        return;
    }
    runWindowsTask(QStringLiteral("remove"), {{QStringLiteral("packages"), selected}});
}

void Optimizer::openInstalledApps()
{
    if (!m_user.isEmpty() && windows()
        && !QDesktopServices::openUrl(QUrl(QStringLiteral("ms-settings:appsfeatures"))))
        setStatus(QStringLiteral("Windows could not open Installed Apps."));
}

void Optimizer::applyBalanced()
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || !requireLicense())
        return;

    const QString balanced = QStringLiteral("{381b4222-f694-41f0-9685-ff5bb260df2e}");
    refreshPower();
    if (activePlanId() != balanced)
        applyPlan(balanced);

    const auto report = activePlanId() == balanced
        ? QStringLiteral("Balanced Windows power plan active.")
        : QStringLiteral("The standard Balanced Windows power plan could not be applied.");
    runWindowsTask(QStringLiteral("set"), {{"id", "gameMode"}, {"enabled", true},
                                           {"context", report}});
}

void Optimizer::setMaximumProfile(bool enabled)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || (enabled && !requireLicense()))
        return;
    const auto &manifest = maximumPlaybook();
    if (enabled && manifest.value(QStringLiteral("version")).toInt() != 1) {
        setStatus(QStringLiteral("The bundled Maximum playbook could not be loaded."));
        emit windowsChanged();
        return;
    }
    runWindowsTask(QStringLiteral("maximum"),
                   {{QStringLiteral("enabled"), enabled},
                    {QStringLiteral("tweaks"), manifest.value(QStringLiteral("tweaks"))},
                    {QStringLiteral("optionalRemovals"), enabled ? maximumRemovalSelection() : QStringList{}}});
}

void Optimizer::runWindowsTask(const QString &operation, const QVariantMap &arguments)
{
#ifdef Q_OS_WIN
    if (m_user.isEmpty())
        return;

    const bool refresh = operation == QStringLiteral("state") || operation == QStringLiteral("apps");
    if (windowsBusy()) {
        if (refresh && m_windowsProcess->property("operation").toString() != operation
            && !m_windowsRefreshQueue.contains(operation))
            m_windowsRefreshQueue.append(operation);
        return;
    }

    QFile script(QStringLiteral(":/src/windows-tuning.ps1"));
    QFile inventory(QStringLiteral(":/src/windows-apps.ps1"));
    QFile bootstrapFile(QStringLiteral(":/src/windows-task-bootstrap.ps1"));
    const bool needsInventory = operation == QStringLiteral("apps") || operation == QStringLiteral("remove")
        || (operation == QStringLiteral("maximum")
            && !arguments.value(QStringLiteral("optionalRemovals")).toStringList().isEmpty());
    wchar_t systemDirectory[MAX_PATH]{};
    const auto length = GetSystemDirectoryW(systemDirectory, MAX_PATH);
    if (!length || length >= MAX_PATH || !script.open(QIODevice::ReadOnly)
        || !bootstrapFile.open(QIODevice::ReadOnly)
        || (needsInventory && !inventory.open(QIODevice::ReadOnly))) {
        setStatus(QStringLiteral("Windows tuning could not start."));
        return;
    }

    auto request = arguments;
    request.insert(QStringLiteral("operation"), operation);
    request.insert(QStringLiteral("exe"), m_graphicsTarget);
    QVariantMap envelope{{QStringLiteral("request"), request},
                         {QStringLiteral("tuning"), QString::fromUtf8(script.readAll())}};
    if (needsInventory)
        envelope.insert(QStringLiteral("inventory"), QString::fromUtf8(inventory.readAll()));
    const auto payload = QJsonDocument::fromVariant(envelope).toJson(QJsonDocument::Compact);
    const QString bootstrap = QString::fromUtf8(bootstrapFile.readAll());
    const QByteArray utf16(reinterpret_cast<const char *>(bootstrap.utf16()), bootstrap.size() * 2);
    const auto context = request.value(QStringLiteral("context")).toString();
    const QString executable = QString::fromWCharArray(systemDirectory, int(length))
        + QStringLiteral("\\WindowsPowerShell\\v1.0\\powershell.exe");

    auto *process = new QProcess(this);
    process->setCreateProcessArgumentsModifier([](QProcess::CreateProcessArguments *arguments) {
        arguments->flags |= CREATE_NO_WINDOW;
    });
    process->setProperty("operation", operation);
    m_windowsProcess = process;
    m_windowsMessage.clear();
    if (needsInventory && operation != QStringLiteral("apps"))
        m_debloatReport.clear();
    emit windowsChanged();
    connect(process, &QProcess::started, this, [process, payload] {
        process->write(payload);
        process->closeWriteChannel();
    });
    process->setProperty("context", context);
    connect(process, &QProcess::finished, this, [this, process](int code, QProcess::ExitStatus status) {
        finishWindowsTask(process, status == QProcess::NormalExit && code == 0);
    });
    connect(process, &QProcess::errorOccurred, this, [this, process](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            finishWindowsTask(process, false);
    });
    if (refresh) {
        QTimer::singleShot(30000, process, [this, process] {
            if (m_windowsProcess != process || process->state() == QProcess::NotRunning)
                return;
            process->setProperty("timedOut", true);
            process->kill();
        });
    }
    process->start(executable, {QStringLiteral("-NoLogo"), QStringLiteral("-NoProfile"),
                                QStringLiteral("-NonInteractive"), QStringLiteral("-EncodedCommand"),
                                QString::fromLatin1(utf16.toBase64())});
#else
    Q_UNUSED(operation);
    Q_UNUSED(arguments);
#endif
}

void Optimizer::finishWindowsTask(QProcess *process, bool succeeded)
{
    if (m_windowsProcess != process)
        return;

    const auto output = QJsonDocument::fromJson(process->readAllStandardOutput());
    const auto result = output.toVariant().toMap();
    if (process->property("timedOut").toBool()) {
        m_windowsMessage = QStringLiteral("Windows did not finish the scan in time. Select Refresh to retry.");
    } else if (!succeeded || !output.isObject()) {
        m_windowsMessage = QStringLiteral("Windows did not return a result.");
        const QString detail = QString::fromUtf8(process->readAllStandardError()).simplified();
        if (!detail.isEmpty() && !detail.contains(QStringLiteral("#< CLIXML")))
            m_windowsMessage += QStringLiteral(" ") + detail.left(240);
        if (result.isEmpty() && process->error() == QProcess::FailedToStart)
            m_windowsMessage = process->errorString();
    } else {
        if (result.contains(QStringLiteral("state")))
            m_tuning = result.value(QStringLiteral("state")).toMap();
        if (result.contains(QStringLiteral("apps")))
            m_installedApps = result.value(QStringLiteral("apps")).toList();
        if (result.contains(QStringLiteral("report")))
            m_debloatReport = result.value(QStringLiteral("report")).toString();
        m_windowsMessage = result.value(QStringLiteral("error")).toString();
        if (m_windowsMessage.isEmpty())
            m_windowsMessage = result.value(QStringLiteral("message")).toString();
    }
    const auto context = process->property("context").toString();
    if (!context.isEmpty())
        m_windowsMessage = context + QLatin1Char(' ') + m_windowsMessage;
    m_windowsProcess = nullptr;
    const bool profileChange = process->property("operation").toString() == QStringLiteral("maximum");
    process->deleteLater();
    if (profileChange)
        refreshPower();
    emit windowsChanged();
    if (!m_windowsRefreshQueue.isEmpty())
        runWindowsTask(m_windowsRefreshQueue.takeFirst());
}
