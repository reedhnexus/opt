#include "optimizer.h"
#include "license.h"
#include "licence-revocation-config.h"

#include <QClipboard>
#include <QCryptographicHash>
#include <QDateTime>
#include <QGuiApplication>
#include <QLocale>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFutureWatcher>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLockFile>
#include <QPasswordDigestor>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QRandomGenerator>
#include <QRegularExpression>
#include <QSaveFile>
#include <QSettings>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QSysInfo>
#include <QUuid>
#include <QtConcurrent>
#include <algorithm>

#ifdef Q_OS_WIN
#include <windows.h>
#include <powrprof.h>
#endif

namespace {
constexpr int iterations = 600000;
constexpr int saltLength = 16;
constexpr int hashLength = 32;

struct AuthResult {
    QString user;
    QString message;
    bool wrongPassword = false;
};

QString profilePath()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation)
        + QStringLiteral("/profile.json");
}

QString licensePath()
{
    return QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation)
        + QStringLiteral("/license.key");
}

QString licenseStatusKey(const QString &id)
{
    return QStringLiteral("license/status/") + id.toLower();
}

bool isLicensePaused(const QString &id)
{
    const auto code = QSettings().value(licenseStatusKey(id)).toString();
    if (code.isEmpty())
        return false;
    const auto update = License::verifyStatusUpdate(code);
    return update.valid && update.id == id.toLower() && update.paused;
}


QByteArray passwordHash(const QString &password, const QByteArray &salt)
{
    return QPasswordDigestor::deriveKeyPbkdf2(
        QCryptographicHash::Sha256, password.toUtf8(), salt, iterations, hashLength);
}

bool equalHashes(const QByteArray &left, const QByteArray &right)
{
    if (left.size() != hashLength || right.size() != hashLength)
        return false;
    volatile unsigned char difference = 0;
    for (int i = 0; i < hashLength; ++i)
        difference = static_cast<unsigned char>(difference | (left.at(i) ^ right.at(i)));
    return difference == 0;
}

AuthResult openProfile(const QString &path, bool create, const QString &user, const QString &password)
{
    if (!QDir().mkpath(QFileInfo(path).absolutePath()))
        return {{}, QStringLiteral("Could not open the local profile folder.")};

    QLockFile lock(path + QStringLiteral(".lock"));
    if (!lock.tryLock(250))
        return {{}, QStringLiteral("Your profile is busy. Try again.")};

    if (create != !QFile::exists(path))
        return {{}, QStringLiteral("The profile changed. Try again.")};

    if (create) {
        QByteArray salt(saltLength, '\0');
        for (auto &byte : salt)
            byte = static_cast<char>(QRandomGenerator::system()->bounded(256));
        const auto hash = passwordHash(password, salt);
        if (hash.size() != hashLength)
            return {{}, QStringLiteral("Could not create a secure profile.")};

        const QJsonObject profile{
            {QStringLiteral("version"), 1},
            {QStringLiteral("name"), user},
            {QStringLiteral("salt"), QString::fromLatin1(salt.toBase64())},
            {QStringLiteral("hash"), QString::fromLatin1(hash.toBase64())}
        };
        QSaveFile output(path);
        const auto data = QJsonDocument(profile).toJson(QJsonDocument::Compact);
        if (!output.open(QIODevice::WriteOnly)
            || !output.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner)
            || output.write(data) != data.size() || !output.commit())
            return {{}, QStringLiteral("Could not save your local profile.")};
        return {user, {}};
    }

    QFile input(path);
    if (!input.open(QIODevice::ReadOnly) || input.size() > 4096)
        return {{}, QStringLiteral("Could not read your local profile.")};

    const auto profile = QJsonDocument::fromJson(input.readAll()).object();
    const auto salt = QByteArray::fromBase64(profile.value(QStringLiteral("salt")).toString().toLatin1());
    const auto expected = QByteArray::fromBase64(profile.value(QStringLiteral("hash")).toString().toLatin1());
    const auto storedName = profile.value(QStringLiteral("name")).toString();
    if (profile.value(QStringLiteral("version")).toInt() != 1 || storedName.isEmpty()
        || salt.size() != saltLength || expected.size() != hashLength)
        return {{}, QStringLiteral("The local profile file is invalid.")};

    if (!equalHashes(passwordHash(password, salt), expected))
        return {{}, QStringLiteral("Incorrect password."), true};
    return {storedName, {}};
}

QString capacityLabel(quint64 used, quint64 total)
{
    constexpr double gib = 1024.0 * 1024.0 * 1024.0;
    return QStringLiteral("%1 / %2 GiB used").arg(double(used) / gib, 0, 'f', 1)
        .arg(double(total) / gib, 0, 'f', 1);
}

#ifdef Q_OS_WIN
QString currentPlanId()
{
    GUID *guid = nullptr;
    if (PowerGetActiveScheme(nullptr, &guid) != ERROR_SUCCESS || !guid)
        return {};
    const QString id = QUuid(*guid).toString();
    LocalFree(guid);
    return id;
}

QString planName(const GUID &guid)
{
    wchar_t name[256]{};
    DWORD size = sizeof(name);
    if (PowerReadFriendlyName(nullptr, &guid, nullptr, nullptr,
                              reinterpret_cast<PUCHAR>(name), &size) != ERROR_SUCCESS)
        return QUuid(guid).toString();
    return QString::fromWCharArray(name, std::min<int>(int(size / sizeof(wchar_t)), 256))
        .section(QChar(u'\0'), 0, 0);
}

bool hasPlan(const QVariantList &plans, const QString &id)
{
    return std::any_of(plans.cbegin(), plans.cend(), [&id](const QVariant &plan) {
        return plan.toMap().value(QStringLiteral("id")).toString() == id;
    });
}

quint64 ticks(const FILETIME &time)
{
    return (quint64(time.dwHighDateTime) << 32) | time.dwLowDateTime;
}
#endif
} // namespace

Optimizer::Optimizer(QObject *parent) : QObject(parent)
{
    connect(&m_timer, &QTimer::timeout, this, &Optimizer::updateMetrics);
    m_timer.setInterval(1500);
    m_machineId = License::machineCode();
    m_graphicsTarget = QSettings().value(QStringLiteral("tuning/graphicsTarget")).toString();
    if (revocationCheckRequired()) {
        m_revocations = License::verifyRevocations(QSettings().value(QStringLiteral("license/revocations")).toByteArray(),
                                                   QDateTime::currentSecsSinceEpoch());
        m_revocationNetwork = new QNetworkAccessManager(this);
        connect(&m_revocationTimer, &QTimer::timeout, this, &Optimizer::refreshRevocations);
        m_revocationTimer.start(5 * 60 * 1000);
        QTimer::singleShot(0, this, &Optimizer::refreshRevocations);
    }
    loadLicense();
}

bool Optimizer::profileExists() const
{
    return QFile::exists(profilePath());
}

bool Optimizer::windows() const
{
#ifdef Q_OS_WIN
    return true;
#else
    return false;
#endif
}

QString Optimizer::machine() const
{
    return QSysInfo::prettyProductName();
}

void Optimizer::authenticate(const QString &name, const QString &password)
{
    if (m_authBusy || !m_user.isEmpty())
        return;
    const auto cleanName = name.simplified();
    const bool create = !profileExists();
    if (password.isEmpty() || password.size() > 128
        || (create && (cleanName.isEmpty() || cleanName.size() > 32 || password.size() < 12))) {
        m_authMessage = create ? QStringLiteral("Enter a name and a password of 12 to 128 characters.")
                               : QStringLiteral("Enter your profile password.");
        emit profileChanged();
        return;
    }

    m_authBusy = true;
    m_authMessage.clear();
    emit profileChanged();
    auto *watcher = new QFutureWatcher<AuthResult>(this);
    connect(watcher, &QFutureWatcher<AuthResult>::finished, this, [this, watcher] {
        const auto result = watcher->result();
        watcher->deleteLater();
        m_user = result.user;
        m_authMessage = result.message;
        if (!m_user.isEmpty()) {
            m_failedAttempts = 0;
            updateMetrics();
            m_timer.start();
            refreshPower();
        }

        if (result.wrongPassword && ++m_failedAttempts >= 3) {
            m_authMessage = QStringLiteral("Incorrect password. Wait a few seconds and retry.");
            QTimer::singleShot(4000, this, [this] {
                m_authBusy = false;
                m_authMessage = QStringLiteral("Incorrect password.");
                emit profileChanged();
            });
        } else {
            m_authBusy = false;
        }
        emit profileChanged();
    });
    watcher->setFuture(QtConcurrent::run(openProfile, profilePath(), create, cleanName, password));
}

void Optimizer::signOut()
{
    if (windowsBusy())
        return;
    m_user.clear();
    m_authMessage.clear();
    m_timer.stop();
    m_monitor.reset();
    m_gameWindows.clear();
    emit gameWindowsChanged();
    emit metricsChanged();
    m_previousIdle = 0;
    m_previousTotal = 0;
    m_cpu = -1;
    setStatus({});
    emit profileChanged();
}

void Optimizer::setStatus(const QString &text)
{
    m_status = text;
    emit statusChanged();
}

void Optimizer::updateMetrics()
{
    checkLicenseExpiry();
    quint64 idle = 0;
    quint64 total = 0;
    quint64 availableMemory = 0;
    quint64 totalMemory = 0;
#ifdef Q_OS_WIN
    FILETIME idleTime{}, kernelTime{}, userTime{};
    if (GetSystemTimes(&idleTime, &kernelTime, &userTime)) {
        idle = ticks(idleTime);
        total = ticks(kernelTime) + ticks(userTime);
    }
    MEMORYSTATUSEX memoryInfo{};
    memoryInfo.dwLength = sizeof(memoryInfo);
    if (GlobalMemoryStatusEx(&memoryInfo)) {
        availableMemory = memoryInfo.ullAvailPhys;
        totalMemory = memoryInfo.ullTotalPhys;
    }
#elif defined(Q_OS_LINUX)
    QFile cpuInfo(QStringLiteral("/proc/stat"));
    if (cpuInfo.open(QIODevice::ReadOnly)) {
        const auto counters = cpuInfo.readLine().simplified().split(' ');
        if (counters.size() >= 9 && counters.first() == "cpu") {
            for (int i = 1; i <= 8; ++i)
                total += counters[i].toULongLong();
            idle = counters[4].toULongLong() + counters[5].toULongLong();
        }
    }
    QFile memoryInfo(QStringLiteral("/proc/meminfo"));
    if (memoryInfo.open(QIODevice::ReadOnly)) {
        while (!memoryInfo.atEnd()) {
            const auto line = memoryInfo.readLine();
            if (line.startsWith("MemTotal:"))
                totalMemory = line.simplified().split(' ').value(1).toULongLong() * 1024;
            if (line.startsWith("MemAvailable:"))
                availableMemory = line.simplified().split(' ').value(1).toULongLong() * 1024;
        }
    }
#endif
    m_cpu = -1;
    if (m_previousTotal && total > m_previousTotal && idle >= m_previousIdle) {
        const double idleFraction = double(idle - m_previousIdle) / (total - m_previousTotal);
        m_cpu = qRound(100 * std::clamp(1.0 - idleFraction, 0.0, 1.0));
    }
    m_previousTotal = total;
    m_previousIdle = idle;

    m_memory = -1;
    m_memoryLabel = QStringLiteral("Memory data unavailable");
    if (totalMemory && availableMemory <= totalMemory) {
        const auto used = totalMemory - availableMemory;
        m_memory = qRound(100.0 * used / totalMemory);
        m_memoryLabel = capacityLabel(used, totalMemory);
    }

    QString volume = QDir::rootPath();
#ifdef Q_OS_WIN
    wchar_t windowsDirectory[MAX_PATH]{};
    const UINT count = GetWindowsDirectoryW(windowsDirectory, MAX_PATH);
    if (count && count < MAX_PATH)
        volume = QString::fromWCharArray(windowsDirectory, int(count));
#endif
    const QStorageInfo storage(volume);
    m_disk = -1;
    m_diskLabel = QStringLiteral("Storage data unavailable");
    if (storage.isValid() && storage.isReady() && storage.bytesTotal() > 0
        && storage.bytesFree() >= 0 && storage.bytesFree() <= storage.bytesTotal()) {
        const auto used = storage.bytesTotal() - storage.bytesFree();
        m_disk = qRound(100.0 * used / storage.bytesTotal());
        m_diskLabel = capacityLabel(used, storage.bytesTotal());
    }
    if (!m_user.isEmpty())
        m_monitor.sample();
    emit metricsChanged();
}

void Optimizer::refreshPower()
{
    if (m_user.isEmpty())
        return;
    m_plans.clear();
    m_activePlan.clear();
    m_activePlanId.clear();
    m_canRestore = false;
#ifdef Q_OS_WIN
    QLockFile powerLock(profilePath() + QStringLiteral(".power.lock"));
    const bool hasPowerLock = powerLock.tryLock(0);
    const auto activeId = currentPlanId();
    m_activePlanId = activeId;
    for (ULONG index = 0; ; ++index) {
        GUID guid{};
        DWORD size = sizeof(guid);
        if (PowerEnumerate(nullptr, nullptr, nullptr, ACCESS_SCHEME, index,
                           reinterpret_cast<UCHAR *>(&guid), &size) != ERROR_SUCCESS)
            break;
        const auto id = QUuid(guid).toString();
        const auto name = planName(guid);
        m_plans.append(QVariantMap{{QStringLiteral("id"), id}, {QStringLiteral("name"), name}});
        if (id == activeId)
            m_activePlan = name;
    }
    QSettings state;
    const auto prior = state.value(QStringLiteral("power/prior")).toString();
    const auto applied = state.value(QStringLiteral("power/applied")).toString();
    m_canRestore = !activeId.isEmpty() && activeId == applied && prior != applied && hasPlan(m_plans, prior);
    const QSettings maximumState(QStringLiteral("HKEY_CURRENT_USER\\Software\\Purvansh Gaming\\Adrenaline\\Maximum"),
                                 QSettings::NativeFormat);
    if (hasPowerLock && !activeId.isEmpty() && !applied.isEmpty() && activeId != applied
        && !maximumState.contains(QStringLiteral("Snapshot")))
        state.remove(QStringLiteral("power"));
#endif
    emit powerChanged();
}

void Optimizer::applyPlan(const QString &id)
{
    if (m_user.isEmpty() || !requireLicense())
        return;
#ifdef Q_OS_WIN
    QLockFile lock(profilePath() + QStringLiteral(".power.lock"));
    if (!lock.tryLock(250)) {
        setStatus(QStringLiteral("Another app window is changing the power plan."));
        return;
    }
    const auto previous = currentPlanId();
    if (previous.isEmpty() || !hasPlan(m_plans, id)) {
        setStatus(QStringLiteral("This power plan is unavailable."));
        return;
    }
    if (previous == id) {
        setStatus(QStringLiteral("This power plan is already active."));
        return;
    }
    QSettings state;
    const auto storedPrior = state.value(QStringLiteral("power/prior")).toString();
    const auto storedApplied = state.value(QStringLiteral("power/applied")).toString();
    const auto prior = storedApplied == previous && hasPlan(m_plans, storedPrior)
        ? storedPrior : previous;
    const GUID guid = QUuid(id);
    state.setValue(QStringLiteral("power/prior"), prior);
    state.setValue(QStringLiteral("power/applied"), id);
    state.sync();
    if (state.status() != QSettings::NoError) {
        setStatus(QStringLiteral("Could not save an undo point. The power plan was left as is."));
        return;
    }
    const DWORD result = PowerSetActiveScheme(nullptr, &guid);
    if (result != ERROR_SUCCESS) {
        state.setValue(QStringLiteral("power/prior"), storedPrior);
        state.setValue(QStringLiteral("power/applied"), storedApplied);
        state.sync();
    } else if (prior == id) {
        state.remove(QStringLiteral("power"));
        state.sync();
    }
    lock.unlock();
    refreshPower();
    setStatus(result == ERROR_SUCCESS ? QStringLiteral("Power plan applied.")
        : QStringLiteral("Windows could not apply this plan (error %1).").arg(result));
#else
    Q_UNUSED(id);
#endif
}

void Optimizer::restorePlan()
{
    if (m_user.isEmpty())
        return;
#ifdef Q_OS_WIN
    QLockFile lock(profilePath() + QStringLiteral(".power.lock"));
    if (!lock.tryLock(250)) {
        setStatus(QStringLiteral("Another app window is changing the power plan."));
        return;
    }
    QSettings state;
    const auto prior = state.value(QStringLiteral("power/prior")).toString();
    const auto applied = state.value(QStringLiteral("power/applied")).toString();
    if (applied.isEmpty() || currentPlanId() != applied || !hasPlan(m_plans, prior)) {
        lock.unlock();
        refreshPower();
        setStatus(QStringLiteral("The saved plan is unavailable or Windows has changed the active plan."));
        return;
    }
    const GUID guid = QUuid(prior);
    const DWORD result = PowerSetActiveScheme(nullptr, &guid);
    if (result == ERROR_SUCCESS) {
        state.remove(QStringLiteral("power"));
        state.sync();
    }
    lock.unlock();
    refreshPower();
    setStatus(result == ERROR_SUCCESS ? QStringLiteral("Previous power plan restored.")
        : QStringLiteral("Windows could not restore the plan (error %1).").arg(result));
#endif
}


// ---------------------------------------------------------------- licensing

QString Optimizer::licenseExpiry() const
{
    if (m_licenseId.isEmpty())
        return {};
    if (m_licenseExpiresAt <= 0)
        return QStringLiteral("Never (lifetime)");
    return QLocale::system().toString(QDateTime::fromSecsSinceEpoch(m_licenseExpiresAt).date(),
                                      QLocale::LongFormat);
}

int Optimizer::licenseDaysLeft() const
{
    if (!m_licensed || m_licenseExpiresAt <= 0)
        return -1;
    const qint64 remaining = m_licenseExpiresAt - QDateTime::currentSecsSinceEpoch();
    return remaining <= 0 ? 0 : int((remaining + 86399) / 86400);
}

void Optimizer::clearLicense(const QString &message)
{
    m_licensed = false;
    m_licensePaused = false;
    m_licenseRevoked = false;
    m_licenseHolder.clear();
    m_licenseTier.clear();
    m_licenseId.clear();
    m_licenseExpiresAt = 0;
    m_licenseMessage = message;
    emit licenseChanged();
}

bool Optimizer::applyLicenseToken(const QString &token, bool persist)
{
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    QSettings state;
    const qint64 lastSeen = state.value(QStringLiteral("license/lastSeen"), 0).toLongLong();
    if (lastSeen > now + 2 * 86400) {
        m_licenseMessage = QStringLiteral("The system clock appears to have been set back. Correct it and try again.");
        emit licenseChanged();
        return false;
    }

    const auto info = License::verify(token, now);
    if (!info.valid) {
        m_licenseMessage = info.error;
        emit licenseChanged();
        return false;
    }

    if (persist) {
        const QString path = licensePath();
        QSaveFile output(path);
        const auto data = token.simplified().remove(QLatin1Char(' ')).toLatin1();
        if (!QDir().mkpath(QFileInfo(path).absolutePath()) || !output.open(QIODevice::WriteOnly)
            || output.write(data) != data.size() || !output.commit()) {
            m_licenseMessage = QStringLiteral("Could not save the licence on this PC.");
            emit licenseChanged();
            return false;
        }
    }

    if (now > lastSeen)
        state.setValue(QStringLiteral("license/lastSeen"), now);
    m_licenseHolder = info.holder;
    m_licenseTier = info.tier;
    m_licenseId = info.id;
    m_licenseExpiresAt = info.expiresAt;
    m_licenseMessage.clear();
    checkLicenseExpiry();
    if (!m_licensed && !m_licenseRevoked && revocationCheckRequired())
        refreshRevocations();
    emit licenseChanged();
    return m_licensed;
}

void Optimizer::loadLicense()
{
    QFile file(licensePath());
    if (!file.exists())
        return;
    if (!file.open(QIODevice::ReadOnly) || file.size() > 4096) {
        m_licenseMessage = QStringLiteral("The saved licence could not be read.");
        return;
    }
    applyLicenseToken(QString::fromLatin1(file.readAll()), false);
}

void Optimizer::checkLicenseExpiry()
{
    if (m_licenseId.isEmpty())
        return;
    if (m_licenseExpiresAt > 0 && QDateTime::currentSecsSinceEpoch() >= m_licenseExpiresAt) {
        clearLicense(QStringLiteral("Your licence has expired."));
        setStatus(QStringLiteral("Your licence has expired. Optimization is locked."));
        return;
    }
    const bool paused = isLicensePaused(m_licenseId);
    const bool revoked = m_revocations.ids.contains(m_licenseId.toLower());
    const auto now = QDateTime::currentSecsSinceEpoch();
    const bool verified = !revocationCheckRequired() || (m_revocations.issuedAt > 0
        && m_revocations.issuedAt <= now + 300 && m_revocations.expiresAt > now);
    const bool licensed = verified && !paused && !revoked;
    if (m_licensed != licensed || m_licensePaused != paused || m_licenseRevoked != revoked) {
        m_licensed = licensed;
        m_licensePaused = paused;
        m_licenseRevoked = revoked;
        emit licenseChanged();
    }
}

bool Optimizer::revocationCheckRequired() const
{
    return windows() && !QByteArrayLiteral(PHANTOM_REVOCATION_URL).isEmpty();
}

void Optimizer::refreshRevocations()
{
    if (!m_revocationNetwork || m_revocationReply)
        return;

    QNetworkRequest request(QUrl(QStringLiteral(PHANTOM_REVOCATION_URL)));
    request.setAttribute(QNetworkRequest::CacheLoadControlAttribute, QNetworkRequest::AlwaysNetwork);
    request.setAttribute(QNetworkRequest::RedirectPolicyAttribute, QNetworkRequest::NoLessSafeRedirectPolicy);
    request.setTransferTimeout(15000);
    request.setRawHeader("Cache-Control", "no-cache");
    auto *reply = m_revocationNetwork->get(request);
    m_revocationReply = reply;
    m_revocationBytes.clear();
    const auto collect = [this, reply] {
        if (reply->bytesAvailable() > License::maxRevocationBytes - m_revocationBytes.size()) {
            reply->abort();
            return;
        }
        m_revocationBytes.append(reply->readAll());
    };
    connect(reply, &QNetworkReply::readyRead, this, collect);
    connect(reply, &QNetworkReply::finished, this, [this, reply, collect] {
        if (reply->error() == QNetworkReply::NoError &&
            reply->bytesAvailable() <= License::maxRevocationBytes - m_revocationBytes.size()) {
            collect();
            const auto now = QDateTime::currentSecsSinceEpoch();
            const auto incoming = License::verifyRevocations(m_revocationBytes, now);
            if (incoming.issuedAt >= m_revocations.issuedAt && incoming.expiresAt > now
                && (m_revocations.ids - incoming.ids).isEmpty()) {
                QSettings().setValue(QStringLiteral("license/revocations"), m_revocationBytes);
                m_revocations = incoming;
            }
        }
        m_revocationBytes.clear();
        m_revocationReply = nullptr;
        reply->deleteLater();
        checkLicenseExpiry();
    });
}

QString Optimizer::licenceAccessMessage() const
{
    if (m_licenseId.isEmpty())
        return QStringLiteral("A licence is required to optimize.");
    if (m_licenseRevoked)
        return QStringLiteral("This licence has been revoked by its issuer.");
    if (m_licensePaused)
        return QStringLiteral("This licence is paused.");
    return QStringLiteral("Licence saved. Connect to the internet to verify its status.");
}

bool Optimizer::requireLicense()
{
    checkLicenseExpiry();
    if (m_licensed)
        return true;
    setStatus(licenceAccessMessage());
    return false;
}

QString Optimizer::submitLicenseCode(const QString &text)
{
    if (text.size() > 16384)
        return QStringLiteral("Paste one complete licence code.");

    static const QRegularExpression codePattern(
        QStringLiteral(R"((?<![\w.-])(?:PVOP1|PVOPSTATUS1)\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+(?![\w.-]))"));
    QString code = text.simplified().remove(QLatin1Char(' '));
    const auto compactMatch = codePattern.match(code);
    if (!compactMatch.hasMatch() || compactMatch.capturedLength() != code.size()) {
        auto matches = codePattern.globalMatch(text);
        if (!matches.hasNext())
            return QStringLiteral("Paste one complete licence code.");
        code = matches.next().captured();
        if (matches.hasNext())
            return QStringLiteral("Paste one complete licence code.");
    }

    if (code.startsWith(QLatin1String("PVOPSTATUS1.")))
        return importLicenseStatus(code) ? QString{} : m_status;
    if (!applyLicenseToken(code, true))
        return m_licenseMessage.isEmpty() ? licenceAccessMessage() : m_licenseMessage;
    setStatus(QStringLiteral("Licence activated. Optimization unlocked."));
    return {};
}

bool Optimizer::importLicenseStatus(const QString &code)
{
    const auto update = License::verifyStatusUpdate(code);
    if (!update.valid) {
        setStatus(update.error);
        return false;
    }
    if (!QDir().mkpath(QFileInfo(licensePath()).absolutePath())) {
        setStatus(QStringLiteral("Could not open the local licence folder."));
        return false;
    }
    QLockFile lock(licensePath() + QStringLiteral(".status.lock"));
    if (!lock.tryLock(250)) {
        setStatus(QStringLiteral("Licence status is busy. Try again."));
        return false;
    }

    QSettings state;
    state.sync();
    const auto key = licenseStatusKey(update.id);
    const auto stored = License::verifyStatusUpdate(state.value(key).toString());
    if (stored.valid && stored.id == update.id && update.sequence <= stored.sequence) {
        setStatus(QStringLiteral("This licence status update has already been applied or is outdated."));
        return false;
    }
    state.setValue(key, code.simplified().remove(QLatin1Char(' ')));
    state.sync();
    if (state.status() != QSettings::NoError) {
        setStatus(QStringLiteral("Could not save the licence status update."));
        return false;
    }
    if (update.id == m_licenseId.toLower())
        checkLicenseExpiry();
    setStatus(update.paused ? QStringLiteral("Pause saved for this licence ID.")
                            : QStringLiteral("Resume saved for this licence ID."));
    return true;
}

void Optimizer::removeLicense()
{
    QFile::remove(licensePath());
    clearLicense({});
    setStatus(QStringLiteral("Licence removed from this PC."));
}

void Optimizer::copyMachineId()
{
    if (auto *clipboard = QGuiApplication::clipboard())
        clipboard->setText(m_machineId);
    setStatus(QStringLiteral("Machine ID copied."));
}

bool Optimizer::performancePower() const
{
    return m_activePlanId == QStringLiteral("{e9a42b02-d5df-448d-aa00-03f14749eb61}")
        || m_activePlanId == QStringLiteral("{8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c}");
}

void Optimizer::setPerformancePower(bool enabled)
{
    if (m_user.isEmpty() || !windows() || windowsBusy() || !requireLicense())
        return;
    refreshPower();
    if (enabled)
        optimizeNow();
    else if (canRestore())
        restorePlan();
    else
        applyPlan(QStringLiteral("{381b4222-f694-41f0-9685-ff5bb260df2e}"));
}

void Optimizer::optimizeNow()
{
    if (m_user.isEmpty() || !requireLicense())
        return;
#ifdef Q_OS_WIN
    const QString ultimate = QUuid(QStringLiteral("{e9a42b02-d5df-448d-aa00-03f14749eb61}")).toString();
    const QString high = QUuid(QStringLiteral("{8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c}")).toString();
    if (m_activePlanId == ultimate || m_activePlanId == high) {
        setStatus(QStringLiteral("Already using a high-performance plan."));
        return;
    }
    if (hasPlan(m_plans, ultimate))
        applyPlan(ultimate);
    else if (hasPlan(m_plans, high))
        applyPlan(high);
    else
        setStatus(QStringLiteral("No high-performance power plan is available on this PC."));
#else
    setStatus(QStringLiteral("Optimization requires Windows."));
#endif
}

void Optimizer::refreshGameWindows()
{
    if (!m_user.isEmpty()) {
        m_gameWindows = m_monitor.games();
        emit gameWindowsChanged();
    }
}

void Optimizer::startGameMonitor(quint32 pid)
{
    if (!m_user.isEmpty() && windows()) {
        m_monitor.track(pid);
        emit metricsChanged();
    }
}

void Optimizer::stopGameMonitor()
{
    m_monitor.stop();
    emit metricsChanged();
}
