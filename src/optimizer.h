#pragma once

#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <QUrl>
#include "hardware-monitor.h"
#include "license.h"

class QProcess;
class QNetworkAccessManager;
class QNetworkReply;

class Optimizer final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool profileExists READ profileExists NOTIFY profileChanged)
    Q_PROPERTY(QString user READ user NOTIFY profileChanged)
    Q_PROPERTY(bool authBusy READ authBusy NOTIFY profileChanged)
    Q_PROPERTY(QString authMessage READ authMessage NOTIFY profileChanged)
    Q_PROPERTY(bool windows READ windows CONSTANT)
    Q_PROPERTY(bool managerDownloading READ managerDownloading NOTIFY managerDownloadChanged)
    Q_PROPERTY(int cpu READ cpu NOTIFY metricsChanged)
    Q_PROPERTY(int memory READ memory NOTIFY metricsChanged)
    Q_PROPERTY(int disk READ disk NOTIFY metricsChanged)
    Q_PROPERTY(QString memoryLabel READ memoryLabel NOTIFY metricsChanged)
    Q_PROPERTY(QString diskLabel READ diskLabel NOTIFY metricsChanged)
    Q_PROPERTY(QString machine READ machine CONSTANT)
    Q_PROPERTY(QVariantList plans READ plans NOTIFY powerChanged)
    Q_PROPERTY(QString activePlan READ activePlan NOTIFY powerChanged)
    Q_PROPERTY(QString activePlanId READ activePlanId NOTIFY powerChanged)
    Q_PROPERTY(bool canRestore READ canRestore NOTIFY powerChanged)
    Q_PROPERTY(QString status READ status NOTIFY statusChanged)
    Q_PROPERTY(bool licensed READ licensed NOTIFY licenseChanged)
    Q_PROPERTY(QString licenseHolder READ licenseHolder NOTIFY licenseChanged)
    Q_PROPERTY(QString licenseTier READ licenseTier NOTIFY licenseChanged)
    Q_PROPERTY(bool licenseRevoked READ licenseRevoked NOTIFY licenseChanged)
    Q_PROPERTY(bool licensePaused READ licensePaused NOTIFY licenseChanged)
    Q_PROPERTY(QString licenseId READ licenseId NOTIFY licenseChanged)
    Q_PROPERTY(QString licenseExpiry READ licenseExpiry NOTIFY licenseChanged)
    Q_PROPERTY(int licenseDaysLeft READ licenseDaysLeft NOTIFY licenseChanged)
    Q_PROPERTY(QString licenseMessage READ licenseMessage NOTIFY licenseChanged)
    Q_PROPERTY(QString machineId READ machineId CONSTANT)
    Q_PROPERTY(bool windowsBusy READ windowsBusy NOTIFY windowsChanged)
    Q_PROPERTY(QVariantMap tuning READ tuning NOTIFY windowsChanged)
    Q_PROPERTY(QVariantList installedApps READ installedApps NOTIFY windowsChanged)
    Q_PROPERTY(QString windowsMessage READ windowsMessage NOTIFY windowsChanged)
    Q_PROPERTY(QString graphicsTarget READ graphicsTarget NOTIFY windowsChanged)
    Q_PROPERTY(QString debloatReport READ debloatReport NOTIFY windowsChanged)
    Q_PROPERTY(QVariantList maximumStoreApps READ maximumStoreApps CONSTANT)
    Q_PROPERTY(QStringList maximumRemovalSelection READ maximumRemovalSelection NOTIFY maximumRemovalChanged)
    Q_PROPERTY(bool performancePower READ performancePower NOTIFY powerChanged)
    Q_PROPERTY(QVariantMap hardware READ hardware NOTIFY metricsChanged)
    Q_PROPERTY(QVariantList gameWindows READ gameWindows NOTIFY gameWindowsChanged)

public:
    explicit Optimizer(QObject *parent = nullptr);
    bool profileExists() const;
    QString user() const { return m_user; }
    bool authBusy() const { return m_authBusy; }
    QString authMessage() const { return m_authMessage; }
    bool windows() const;
    bool managerDownloading() const { return m_managerDownloading; }
    int cpu() const { return m_cpu; }
    int memory() const { return m_memory; }
    int disk() const { return m_disk; }
    QString memoryLabel() const { return m_memoryLabel; }
    QString diskLabel() const { return m_diskLabel; }
    QString machine() const;
    QVariantList plans() const { return m_plans; }
    QString activePlan() const { return m_activePlan; }
    QString activePlanId() const { return m_activePlanId; }
    bool canRestore() const { return m_canRestore; }
    QString status() const { return m_status; }
    bool licensed() const { return m_licensed; }
    bool licenseRevoked() const { return m_licenseRevoked; }
    bool licensePaused() const { return m_licensePaused; }
    QString licenseHolder() const { return m_licenseHolder; }
    QString licenseTier() const { return m_licenseTier; }
    QString licenseId() const { return m_licenseId; }
    QString licenseExpiry() const;
    int licenseDaysLeft() const;
    QString licenseMessage() const { return m_licenseMessage; }
    QString machineId() const { return m_machineId; }

    Q_INVOKABLE void authenticate(const QString &name, const QString &password);
    Q_INVOKABLE void signOut();
    Q_INVOKABLE void refreshPower();
    Q_INVOKABLE void applyPlan(const QString &id);
    Q_INVOKABLE void restorePlan();
    Q_INVOKABLE void optimizeNow();
    Q_INVOKABLE QString submitLicenseCode(const QString &text);
    Q_INVOKABLE void removeLicense();
    Q_INVOKABLE void copyMachineId();
    bool windowsBusy() const { return m_windowsProcess != nullptr; }
    QVariantMap tuning() const { return m_tuning; }
    QVariantList installedApps() const { return m_installedApps; }
    QString windowsMessage() const { return m_windowsMessage; }
    QString graphicsTarget() const { return m_graphicsTarget; }
    QString debloatReport() const { return m_debloatReport; }

    Q_INVOKABLE void refreshTuning();
    Q_INVOKABLE void setTuning(const QString &id, bool enabled);
    Q_INVOKABLE void setGraphicsTarget(const QUrl &url);
    Q_INVOKABLE void refreshInstalledApps();
    Q_INVOKABLE void removeApps(const QStringList &packages);
    Q_INVOKABLE void applyBalanced();
    Q_INVOKABLE void setMaximumProfile(bool enabled);
    Q_INVOKABLE QString applyPhantomWallpaper();
    Q_INVOKABLE QString saveCurrentWallpaper(const QUrl &destination);
    Q_INVOKABLE bool openWallpaperSettings();
    Q_INVOKABLE QString phantomManagerCompatibility() const;
    Q_INVOKABLE bool openWindowsActivation();
    Q_INVOKABLE QString openPhantomManager();
    Q_INVOKABLE bool openPhantomManagerDownload();
    Q_INVOKABLE QString importPhantomManager(const QUrl &file);
    Q_INVOKABLE void startPhantomManagerDownload();
    Q_INVOKABLE void setMaximumAppRemoval(const QString &package, bool enabled);
    Q_INVOKABLE void setPerformancePower(bool enabled);
    QVariantList maximumStoreApps() const;
    QStringList maximumRemovalSelection() const;
    bool performancePower() const;
    Q_INVOKABLE void refreshGameWindows();
    Q_INVOKABLE void startGameMonitor(quint32 pid);
    Q_INVOKABLE void stopGameMonitor();
    QVariantMap hardware() const { return m_monitor.reading(); }
    QVariantList gameWindows() const { return m_gameWindows; }

signals:
    void managerDownloadChanged();
    void managerDownloadFinished(const QString &error);
    void profileChanged();
    void metricsChanged();
    void powerChanged();
    void statusChanged();
    void licenseChanged();
    void windowsChanged();
    void maximumRemovalChanged();
    void gameWindowsChanged();

private:
    bool m_managerDownloading = false;
    void runWindowsTask(const QString &operation, const QVariantMap &arguments = {});
    void finishWindowsTask(QProcess *process, bool succeeded);
    QProcess *m_windowsProcess = nullptr;
    QStringList m_windowsRefreshQueue;
    HardwareMonitor m_monitor;
    QVariantList m_gameWindows;
    QVariantMap m_tuning;
    QVariantList m_installedApps;
    QString m_windowsMessage;
    QString m_graphicsTarget;
    QString m_debloatReport;
    bool requireLicense();
    bool applyLicenseToken(const QString &token, bool persist);
    bool importLicenseStatus(const QString &code);
    void loadLicense();
    void clearLicense(const QString &message);
    void checkLicenseExpiry();
    void refreshRevocations();
    bool revocationCheckRequired() const;
    QString licenceAccessMessage() const;
    QNetworkAccessManager *m_revocationNetwork = nullptr;
    QNetworkReply *m_revocationReply = nullptr;
    License::RevocationList m_revocations;
    QByteArray m_revocationBytes;
    QTimer m_revocationTimer;
    bool m_licenseRevoked = false;
    void updateMetrics();
    void setStatus(const QString &text);
    QTimer m_timer;
    QString m_user;
    QString m_authMessage;
    QString m_status;
    QString m_memoryLabel = QStringLiteral("Waiting for data");
    QString m_diskLabel = QStringLiteral("Waiting for data");
    QString m_licenseHolder;
    QString m_licenseTier;
    QString m_licenseId;
    QString m_licenseMessage;
    QString m_machineId;
    qint64 m_licenseExpiresAt = 0;
    bool m_licensed = false;
    bool m_licensePaused = false;
    QString m_activePlan;
    QString m_activePlanId;
    QVariantList m_plans;
    quint64 m_previousIdle = 0;
    quint64 m_previousTotal = 0;
    int m_failedAttempts = 0;
    int m_cpu = -1;
    int m_memory = -1;
    int m_disk = -1;
    bool m_authBusy = false;
    bool m_canRestore = false;
};
