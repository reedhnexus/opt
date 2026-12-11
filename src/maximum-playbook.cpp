#include "optimizer.h"

#include <QCryptographicHash>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSettings>
#include <QStandardPaths>

namespace {
const auto pathSetting = QStringLiteral("playbook/revisionFile");
const auto originalName = QStringLiteral("Revi-PB-26.10.apbx");

bool isRevision2610(const QString &path)
{
    if (!QFileInfo(path).isFile())
        return false;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly) || file.size() != 33608065)
        return false;
    QCryptographicHash hash(QCryptographicHash::Sha256);
    return hash.addData(&file)
        && hash.result().toHex() == "7698b591b0b2d46bc99b3ffe9dbd7ec560a3fbee3ec8dee2731caead5546c74a";
}
}

bool Optimizer::prepareMaximumPlaybook()
{
    if (m_user.isEmpty() || !windows() || !requireLicense())
        return false;

    const auto saved = QSettings().value(pathSetting).toString();
    if (!saved.isEmpty() && isRevision2610(saved))
        return setMaximumPlaybookPath(saved);

    const auto downloads = QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
    if (!downloads.isEmpty()) {
        const auto candidate = QDir(downloads).filePath(originalName);
        if (isRevision2610(candidate))
            return setMaximumPlaybookPath(candidate);
    }
    setMaximumPlaybookPath({});
    return false;
}

bool Optimizer::selectMaximumPlaybook(const QUrl &url)
{
    if (m_user.isEmpty() || !windows() || !requireLicense() || !url.isLocalFile())
        return false;
    const auto path = url.toLocalFile();
    if (!isRevision2610(path)) {
        setStatus(QStringLiteral("Choose the original ReviOS 26.10 playbook. Its release checksum must match."));
        return false;
    }
    QSettings().setValue(pathSetting, path);
    return setMaximumPlaybookPath(path);
}

bool Optimizer::setMaximumPlaybookPath(const QString &path)
{
    if (m_maximumPlaybookPath != path) {
        m_maximumPlaybookPath = path;
        emit maximumPlaybookChanged();
    }
    return !path.isEmpty();
}

QString Optimizer::maximumPlaybookName() const
{
    return QFileInfo(m_maximumPlaybookPath).fileName();
}

void Optimizer::showMaximumPlaybookFolder()
{
    if (m_user.isEmpty() || !windows() || !requireLicense())
        return;
    if (!isRevision2610(m_maximumPlaybookPath)) {
        setMaximumPlaybookPath({});
        setStatus(QStringLiteral("The playbook moved or changed. Select it again."));
        return;
    }
    const auto folder = QFileInfo(m_maximumPlaybookPath).absolutePath();
    if (!QDesktopServices::openUrl(QUrl::fromLocalFile(folder)))
        setStatus(QStringLiteral("Windows could not open the playbook folder."));
}
