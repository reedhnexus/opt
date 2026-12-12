#include "phantom-manager.h"
#include "optimizer.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDesktopServices>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QFileInfo>
#include <QLockFile>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkProxyFactory>
#include <QProcess>
#include <QSaveFile>
#include <QSettings>
#include <QUrlQuery>
#include <QUuid>

namespace {
const QString releaseUrl = QStringLiteral(
    "https://github.com/Atlas-OS/Atlas/releases/download/0.6.2/AtlasManager.exe");
constexpr qint64 managerSize = 28520448;
const QByteArray managerDigest = QByteArray::fromHex(
    "26c1152dafaa5e500fbfc27f0e4305c4ad94c46ab0d847dfb6cb72b9fef35d81");

QString managerPath()
{
    return QDir(QCoreApplication::applicationDirPath()).filePath(
        QStringLiteral("AtlasManager.exe"));
}

bool hasVerifiedDownload(const QString &path)
{
    QFile file(path);
    QCryptographicHash hash(QCryptographicHash::Sha256);
    return file.open(QIODevice::ReadOnly) && file.size() == managerSize
        && hash.addData(&file) && hash.result() == managerDigest;
}
}

PhantomManager::DownloadResult PhantomManager::prepare()
{
    const QString path = managerPath();
    QLockFile lock(path + QStringLiteral(".lock"));
    if (!lock.tryLock(2000))
        return Busy;
    if (hasVerifiedDownload(path))
        return Ready;
    QSaveFile output(path);
    if (!output.open(QIODevice::WriteOnly))
        return WriteError;

    QNetworkProxyFactory::setUseSystemConfiguration(true);
    QNetworkAccessManager network;
    // GitHub release redirects expire. Always obtain a fresh redirect for this run.
    QUrl url(releaseUrl);
    QUrlQuery query;
    query.addQueryItem(QStringLiteral("download"), QUuid::createUuid().toString(QUuid::WithoutBraces));
    url.setQuery(query);
    QNetworkRequest request(url);
    request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setRawHeader("Cache-Control", "no-cache, no-store");
    request.setTransferTimeout(30000);
    auto *reply = network.get(request);
    reply->setReadBufferSize(128 * 1024);
    QCryptographicHash hash(QCryptographicHash::Sha256);
    qint64 size = 0;
    DownloadResult result = Ready;
    const auto saveBytes = [&] {
        if (result != Ready)
            return;
        const QByteArray bytes = reply->readAll();
        size += bytes.size();
        if (size > managerSize) {
            result = IntegrityError;
            reply->abort();
        } else if (output.write(bytes) != bytes.size()) {
            result = WriteError;
            reply->abort();
        } else {
            hash.addData(bytes);
        }
    };

    QEventLoop loop;
    QTimer deadline;
    deadline.setSingleShot(true);
    QObject::connect(&deadline, &QTimer::timeout, reply, &QNetworkReply::abort);
    QObject::connect(reply, &QNetworkReply::readyRead, &loop, saveBytes);
    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    deadline.start(120000);
    if (!reply->isFinished())
        loop.exec();
    if (result != Ready)
        return result;
    if (reply->error() != QNetworkReply::NoError)
        return NetworkError;
    saveBytes();
    if (result != Ready)
        return result;
    if (size != managerSize || hash.result() != managerDigest)
        return IntegrityError;
    return output.commit() ? Ready : WriteError;
}

bool PhantomManager::removeDownloaded()
{
    const QString path = managerPath();
    QLockFile lock(path + QStringLiteral(".lock"));
    return lock.tryLock(2000) && (!QFile::exists(path) || QFile::remove(path));
}

QString Optimizer::phantomManagerCompatibility() const
{
#ifdef Q_OS_WIN
    const QSettings version(QStringLiteral(
        "HKEY_LOCAL_MACHINE\\SOFTWARE\\Microsoft\\Windows NT\\CurrentVersion"),
        QSettings::Registry64Format);
    const auto edition = version.value(QStringLiteral("EditionID")).toString();
    const auto installation = version.value(QStringLiteral("InstallationType")).toString();
    const auto build = version.value(QStringLiteral("CurrentBuildNumber")).toInt();
    if (build < 22000 || installation != QLatin1String("Client"))
        return QStringLiteral("Phantom Manager requires a supported Windows 11 desktop edition.");
    if (edition.startsWith(QLatin1String("Core")))
        return QStringLiteral("Upgrade to and activate Windows 11 Pro. For upgrade help, contact Vox or Purvansh Gaming.");
    if (edition == QLatin1String("Professional") || edition == QLatin1String("ProfessionalN")
        || edition.startsWith(QLatin1String("ProfessionalWorkstation"))
        || edition.startsWith(QLatin1String("ProfessionalEducation"))
        || edition == QLatin1String("Enterprise") || edition == QLatin1String("EnterpriseN")
        || edition == QLatin1String("Education") || edition == QLatin1String("EducationN"))
        return {};
    return QStringLiteral("This edition is unsupported. Use Windows 11 Pro, Education, or Enterprise. For upgrade help, contact Vox or Purvansh Gaming.");
#else
    return QStringLiteral("Phantom Manager requires Windows 11.");
#endif
}

bool Optimizer::openWindowsActivation()
{
    return windows() && QDesktopServices::openUrl(QUrl(QStringLiteral("ms-settings:activation")));
}

QString Optimizer::openPhantomManager()
{
    const QString compatibility = phantomManagerCompatibility();
    if (!compatibility.isEmpty())
        return compatibility;
    const QString path = managerPath();
    if (!hasVerifiedDownload(path))
        return QStringLiteral("The verified download is missing or damaged. Select Retry download.");
    return QProcess::startDetached(path, {}, QFileInfo(path).absolutePath()) ? QString{} :
        QStringLiteral("Windows could not start the verified setup. Check Windows Security or contact support.");
}

bool Optimizer::openPhantomManagerDownload()
{
    return phantomManagerCompatibility().isEmpty() && QDesktopServices::openUrl(QUrl(releaseUrl));
}

QString Optimizer::importPhantomManager(const QUrl &file)
{
    const auto compatibility = phantomManagerCompatibility();
    if (!compatibility.isEmpty())
        return compatibility;
    if (!file.isLocalFile())
        return QStringLiteral("Choose the downloaded AtlasManager.exe from this PC.");
    QFile input(file.toLocalFile());
    if (!input.open(QIODevice::ReadOnly) || input.size() != managerSize)
        return QStringLiteral("Choose the complete official Atlas Manager 0.6.2 download.");

    const QString path = managerPath();
    QLockFile lock(path + QStringLiteral(".lock"));
    if (!lock.tryLock(2000))
        return QStringLiteral("Another download is in progress.");
    if (hasVerifiedDownload(path))
        return {};

    QSaveFile output(path);
    if (!output.open(QIODevice::WriteOnly))
        return QStringLiteral("Phantom could not write to its install folder.");
    QCryptographicHash hash(QCryptographicHash::Sha256);
    qint64 total = 0;
    while (!input.atEnd()) {
        const auto data = input.read(128 * 1024);
        total += data.size();
        if (data.isEmpty() || total > managerSize)
            return QStringLiteral("The downloaded file could not be read or has changed.");
        if (output.write(data) != data.size())
            return QStringLiteral("Phantom could not write to its install folder.");
        hash.addData(data);
    }
    if (total != managerSize || hash.result() != managerDigest)
        return QStringLiteral("The file does not match the official Atlas Manager 0.6.2 download.");
    return output.commit() ? QString{} : QStringLiteral("Phantom could not save the verified download.");
}

void Optimizer::startPhantomManagerDownload()
{
    if (!phantomManagerCompatibility().isEmpty() || m_managerDownloading)
        return;

    auto *process = new QProcess(this);
    const auto complete = [this, process](const QString &error) {
        m_managerDownloading = false;
        process->deleteLater();
        emit managerDownloadChanged();
        emit managerDownloadFinished(error);
    };
    connect(process, &QProcess::finished, this, [complete](int code, QProcess::ExitStatus status) {
        using namespace PhantomManager;
        if (status == QProcess::NormalExit) {
            switch (code) {
            case Ready: complete({}); return;
            case Busy: complete(QStringLiteral("Another download is in progress.")); return;
            case WriteError: complete(QStringLiteral("Phantom could not write to its install folder.")); return;
            case NetworkError: complete(QStringLiteral("The download did not complete. Retry or download in your browser.")); return;
            case IntegrityError: complete(QStringLiteral("The download did not match the official release. Retry or import the official file.")); return;
            }
        }
        complete(QStringLiteral("The download helper stopped unexpectedly."));
    });
    connect(process, &QProcess::errorOccurred, this, [complete](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            complete(QStringLiteral("Windows could not start the download helper."));
    });
    m_managerDownloading = true;
    emit managerDownloadChanged();
    process->start(QCoreApplication::applicationFilePath(),
                   {QStringLiteral("--prepare-phantom-manager")});
}
