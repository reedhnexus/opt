#include "optimizer.h"

#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QProcess>
#include <QSettings>

#ifdef Q_OS_WIN
#include <windows.h>
#include <shellapi.h>
#endif

void Optimizer::refreshTuning()
{
    runWindowsTask(QStringLiteral("state"));
}

void Optimizer::setTuning(const QString &id, bool enabled)
{
    static const QStringList supported{"telemetry", "background", "storage", "gpu", "hypervisor"};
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

void Optimizer::refreshRemovableApps()
{
    runWindowsTask(QStringLiteral("apps"));
}

void Optimizer::removeApps(const QStringList &packages)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || packages.isEmpty() || !requireLicense())
        return;

    QStringList selected;
    for (const auto &package : packages) {
        for (const auto &app : m_removableApps) {
            if (package == app.toMap().value(QStringLiteral("id")).toString() && !selected.contains(package)) {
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

void Optimizer::restartAsAdmin()
{
#ifdef Q_OS_WIN
    if (m_user.isEmpty() || windowsBusy())
        return;
    const auto path = QDir::toNativeSeparators(QCoreApplication::applicationFilePath());
    const auto folder = QDir::toNativeSeparators(QCoreApplication::applicationDirPath());
    const auto result = ShellExecuteW(nullptr, L"runas", reinterpret_cast<LPCWSTR>(path.utf16()),
                                     nullptr, reinterpret_cast<LPCWSTR>(folder.utf16()), SW_SHOWNORMAL);
    if (reinterpret_cast<INT_PTR>(result) > 32)
        QCoreApplication::quit();
    else
        setStatus(QStringLiteral("Administrator restart was declined or Windows could not launch the app."));
#endif
}

void Optimizer::runWindowsTask(const QString &operation, const QVariantMap &arguments)
{
#ifdef Q_OS_WIN
    if (m_user.isEmpty() || windowsBusy())
        return;

    QFile script(QStringLiteral(":/src/windows-tuning.ps1"));
    wchar_t systemDirectory[MAX_PATH]{};
    const auto length = GetSystemDirectoryW(systemDirectory, MAX_PATH);
    if (!length || length >= MAX_PATH || !script.open(QIODevice::ReadOnly)) {
        setStatus(QStringLiteral("Windows tuning could not start."));
        return;
    }

    auto request = arguments;
    request.insert(QStringLiteral("operation"), operation);
    request.insert(QStringLiteral("exe"), m_graphicsTarget);
    const auto json = QJsonDocument::fromVariant(request).toJson(QJsonDocument::Compact).toBase64();
    const auto command = QStringLiteral("$request = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String('%1')) | ConvertFrom-Json\n%2")
        .arg(QString::fromLatin1(json), QString::fromUtf8(script.readAll()));
    // Windows PowerShell accepts UTF-16LE as the encoded command.
    const QByteArray utf16(reinterpret_cast<const char *>(command.utf16()), command.size() * 2);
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
            m_removableApps = result.value(QStringLiteral("apps")).toList();
        if (result.contains(QStringLiteral("report")))
            m_debloatReport = result.value(QStringLiteral("report")).toString();
        m_windowsMessage = result.value(QStringLiteral("error")).toString();
        if (m_windowsMessage.isEmpty())
            m_windowsMessage = result.value(QStringLiteral("message")).toString();
    }
    m_windowsProcess = nullptr;
    process->deleteLater();
    emit windowsChanged();
}
