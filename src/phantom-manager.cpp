#include "phantom-manager.h"
#include "optimizer.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QLockFile>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QProcess>
#include <QSaveFile>

namespace {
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

bool PhantomManager::prepare()
{
    const QString path = managerPath();
    QLockFile lock(path + QStringLiteral(".lock"));
    if (!lock.tryLock(2000))
        return false;
    if (hasVerifiedDownload(path))
        return true;
    QSaveFile output(path);
    if (!output.open(QIODevice::WriteOnly))
        return false;

    QNetworkAccessManager network;
    QNetworkRequest request(QUrl(QStringLiteral(
        "https://github.com/Atlas-OS/Atlas/releases/download/0.6.2/AtlasManager.exe")));
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute,
                         QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(20000);
    auto *reply = network.get(request);
    reply->setReadBufferSize(128 * 1024);
    QCryptographicHash hash(QCryptographicHash::Sha256);
    qint64 size = 0;
    bool failed = false;
    const auto saveBytes = [&] {
        if (failed)
            return;
        const QByteArray bytes = reply->readAll();
        size += bytes.size();
        if (size > managerSize || output.write(bytes) != bytes.size()) {
            failed = true;
            reply->abort();
            return;
        }
        hash.addData(bytes);
    };

    QEventLoop loop;
    QTimer deadline;
    deadline.setSingleShot(true);
    QObject::connect(&deadline, &QTimer::timeout, reply, &QNetworkReply::abort);
    QObject::connect(reply, &QNetworkReply::readyRead, &loop, saveBytes);
    QObject::connect(reply, &QNetworkReply::finished, &loop, &QEventLoop::quit);
    deadline.start(120000);
    loop.exec();
    saveBytes();
    return !failed && reply->error() == QNetworkReply::NoError && size == managerSize
        && hash.result() == managerDigest && output.commit();
}

bool PhantomManager::removeDownloaded()
{
    const QString path = managerPath();
    QLockFile lock(path + QStringLiteral(".lock"));
    return lock.tryLock(2000) && (!QFile::exists(path) || QFile::remove(path));
}

bool PhantomManager::openInstaller()
{
    const QString path = managerPath();
    return hasVerifiedDownload(path) && QProcess::startDetached(path, {});
}

bool Optimizer::openPhantomManager()
{
    return windows() && PhantomManager::openInstaller();
}

void Optimizer::startPhantomManagerDownload()
{
    if (!windows() || m_managerDownloading)
        return;

    auto *process = new QProcess(this);
    const auto complete = [this, process](bool success) {
        m_managerDownloading = false;
        process->deleteLater();
        emit managerDownloadChanged();
        emit managerDownloadFinished(success);
    };
    connect(process, &QProcess::finished, this, [complete](int code, QProcess::ExitStatus status) {
        complete(status == QProcess::NormalExit && code == 0);
    });
    connect(process, &QProcess::errorOccurred, this, [complete](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            complete(false);
    });
    m_managerDownloading = true;
    emit managerDownloadChanged();
    process->start(QCoreApplication::applicationFilePath(),
                   {QStringLiteral("--prepare-phantom-manager")});
}
