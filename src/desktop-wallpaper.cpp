#include "optimizer.h"

#include <QDesktopServices>
#include <QDir>
#include <QImage>
#include <QSaveFile>
#include <QStandardPaths>

#ifdef Q_OS_WIN
#include <windows.h>

namespace {
QByteArray userSid(HANDLE process)
{
    HANDLE token = nullptr;
    if (!OpenProcessToken(process, TOKEN_QUERY, &token))
        return {};
    DWORD required = 0;
    GetTokenInformation(token, TokenUser, nullptr, 0, &required);
    QByteArray data(required, Qt::Uninitialized);
    const bool read = required && GetTokenInformation(token, TokenUser, data.data(), required, &required);
    CloseHandle(token);
    if (!read)
        return {};
    const auto sid = reinterpret_cast<const TOKEN_USER *>(data.constData())->User.Sid;
    return QByteArray(static_cast<const char *>(sid), GetLengthSid(sid));
}

bool isDesktopUser()
{
    const auto shell = GetShellWindow();
    if (!shell)
        return false;
    DWORD pid = 0;
    if (!GetWindowThreadProcessId(shell, &pid))
        return false;
    const HANDLE process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!process)
        return false;
    const QByteArray shellUser = userSid(process);
    CloseHandle(process);
    return !shellUser.isEmpty() && shellUser == userSid(GetCurrentProcess());
}
}
#endif

QString Optimizer::applyPhantomWallpaper()
{
#ifdef Q_OS_WIN
    if (!isDesktopUser())
        return QStringLiteral("Open Phantom as the signed-in desktop user to change the wallpaper.");
    const auto dataDirectory = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
    if (dataDirectory.isEmpty() || !QDir().mkpath(dataDirectory))
        return QStringLiteral("Could not prepare the wallpaper folder.");

    const auto path = QDir::toNativeSeparators(QDir(dataDirectory).filePath(QStringLiteral("phantom-wallpaper.bmp")));
    const QImage image(QStringLiteral(":/ui/wallpaper/phantom.jpg"));
    if (image.isNull())
        return QStringLiteral("The Phantom wallpaper is missing.");
    QSaveFile output(path);
    if (!output.open(QIODevice::WriteOnly) || !image.save(&output, "BMP") || !output.commit())
        return QStringLiteral("Could not save the Phantom wallpaper.");

    auto nativePath = path.toStdWString();
    if (!SystemParametersInfoW(SPI_SETDESKWALLPAPER, 0, nativePath.data(), SPIF_UPDATEINIFILE | SPIF_SENDCHANGE))
        return QStringLiteral("Windows could not set the wallpaper. Check Personalization settings.");
    return QStringLiteral("Phantom wallpaper set.");
#else
    return QStringLiteral("Wallpaper changes require Windows.");
#endif
}

QString Optimizer::saveCurrentWallpaper(const QUrl &destination)
{
#ifdef Q_OS_WIN
    if (!destination.isLocalFile())
        return QStringLiteral("Choose a folder on this PC or an external drive.");
    if (!isDesktopUser())
        return QStringLiteral("Open Phantom as the signed-in desktop user to save the wallpaper.");

    wchar_t path[MAX_PATH]{};
    if (!SystemParametersInfoW(SPI_GETDESKWALLPAPER, MAX_PATH, path, 0) || !path[0])
        return QStringLiteral("Windows did not provide a wallpaper image.");
    QImage image(QString::fromWCharArray(path));
    if (image.isNull())
        return QStringLiteral("Could not read the current wallpaper image.");

    QSaveFile output(destination.toLocalFile());
    if (!output.open(QIODevice::WriteOnly) || !image.save(&output, "PNG") || !output.commit())
        return QStringLiteral("Could not save a copy of the current wallpaper.");
    return QStringLiteral("Wallpaper copy saved.");
#else
    Q_UNUSED(destination);
    return QStringLiteral("Wallpaper backup requires Windows.");
#endif
}

bool Optimizer::openWallpaperSettings()
{
    return windows() && QDesktopServices::openUrl(QUrl(QStringLiteral("ms-settings:personalization-background")));
}
