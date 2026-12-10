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
    if (!m_user.isEmpty() && windows())
        QDesktopServices::openUrl(QUrl(QStringLiteral("ms-settings:appsfeatures")));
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

void Optimizer::runWindowsTask(const QString &operation, const QVariantMap &arguments)
{
#ifdef Q_OS_WIN
    if (m_user.isEmpty() || windowsBusy())
        return;

    QFile script(QStringLiteral(":/src/windows-tuning.ps1"));
    QFile inventory(QStringLiteral(":/src/windows-apps.ps1"));
    wchar_t systemDirectory[MAX_PATH]{};
    const auto length = GetSystemDirectoryW(systemDirectory, MAX_PATH);
    if (!length || length >= MAX_PATH || !script.open(QIODevice::ReadOnly)
        || !inventory.open(QIODevice::ReadOnly)) {
        setStatus(QStringLiteral("Windows tuning could not start."));
        return;
    }

    auto request = arguments;
    request.insert(QStringLiteral("operation"), operation);
    request.insert(QStringLiteral("exe"), m_graphicsTarget);
    const auto json = QJsonDocument::fromVariant(request).toJson(QJsonDocument::Compact).toBase64();
    const auto payload = QByteArray("$request = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('")
        + json + "')) | ConvertFrom-Json\n" + inventory.readAll() + '\n' + script.readAll();
    // Keep the app's embedded script and request out of the Windows command-line length limit.
    const QString bootstrap = QStringLiteral(
        "$source = [Console]::In.ReadToEnd(); & ([ScriptBlock]::Create($source))");
    const QByteArray utf16(reinterpret_cast<const char *>(bootstrap.utf16()), bootstrap.size() * 2);
    const auto context = request.value(QStringLiteral("context")).toString();
    const QString executable = QString::fromWCharArray(systemDirectory, int(length))
        + QStringLiteral("\\WindowsPowerShell\\v1.0\\powershell.exe");

    auto *process = new QProcess(this);
    process->setCreateProcessArgumentsModifier([](QProcess::CreateProcessArguments *arguments) {
        arguments->flags |= CREATE_NO_WINDOW;
    });
    m_windowsProcess = process;
    m_windowsMessage.clear();
    if (operation == QStringLiteral("remove") || operation == QStringLiteral("apps"))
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
    if (!succeeded || !output.isObject()) {
        m_windowsMessage = QStringLiteral("Windows did not return a result.");
        const QString detail = QString::fromUtf8(process->readAllStandardError()).simplified();
        if (!detail.isEmpty())
            m_windowsMessage += QStringLiteral(" ") + detail.left(500);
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
    process->deleteLater();
    emit windowsChanged();
}
