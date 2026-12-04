#pragma once

#include <QObject>
#include <QStringList>
#include <QTimer>
#include <QVariantList>

class Optimizer final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool profileExists READ profileExists NOTIFY profileChanged)
    Q_PROPERTY(QString user READ user NOTIFY profileChanged)
    Q_PROPERTY(bool authBusy READ authBusy NOTIFY profileChanged)
    Q_PROPERTY(QString authMessage READ authMessage NOTIFY profileChanged)
    Q_PROPERTY(bool windows READ windows CONSTANT)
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

public:
    explicit Optimizer(QObject *parent = nullptr);
    bool profileExists() const;
    QString user() const { return m_user; }
    bool authBusy() const { return m_authBusy; }
    QString authMessage() const { return m_authMessage; }
    bool windows() const;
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

    Q_INVOKABLE void authenticate(const QString &name, const QString &password);
    Q_INVOKABLE void signOut();
    Q_INVOKABLE void refreshPower();
    Q_INVOKABLE void applyPlan(const QString &id);
    Q_INVOKABLE void restorePlan();
    Q_INVOKABLE void openSettings(const QString &page);

signals:
    void profileChanged();
    void metricsChanged();
    void powerChanged();
    void statusChanged();

private:
    void updateMetrics();
    void setStatus(const QString &text);
    QTimer m_timer;
    QString m_user;
    QString m_authMessage;
    QString m_status;
    QString m_memoryLabel = QStringLiteral("Waiting for data");
    QString m_diskLabel = QStringLiteral("Waiting for data");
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
