#pragma once

#include <QObject>
#include <QString>
#include <QTimer>
#include <qqmlintegration.h>

class HotspotWatcher : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool active READ isActive NOTIFY statusChanged)
    Q_PROPERTY(QString ssid READ ssid NOTIFY statusChanged)
    Q_PROPERTY(int clientCount READ clientCount NOTIFY statusChanged)
    Q_PROPERTY(qulonglong rxBps READ rxBps NOTIFY statsChanged)
    Q_PROPERTY(qulonglong txBps READ txBps NOTIFY statsChanged)
    Q_PROPERTY(QString speedFormatted READ speedFormatted NOTIFY statsChanged)
    Q_PROPERTY(bool privacyActive READ isPrivacyActive NOTIFY privacyChanged)
    Q_PROPERTY(int threatCount READ threatCount NOTIFY threatChanged)
    Q_PROPERTY(QString lastThreat READ lastThreat NOTIFY threatChanged)

public:
    explicit HotspotWatcher(QObject *parent = nullptr);
    ~HotspotWatcher() override = default;

    bool isActive() const { return m_active; }
    QString ssid() const { return m_ssid; }
    int clientCount() const { return m_clientCount; }
    qulonglong rxBps() const { return m_rxBps; }
    qulonglong txBps() const { return m_txBps; }
    QString speedFormatted() const;
    bool isPrivacyActive() const { return m_privacyActive; }
    int threatCount() const { return m_threatCount; }
    QString lastThreat() const { return m_lastThreat; }

    Q_INVOKABLE void togglePrivacy();
    Q_INVOKABLE void openDashboard();
    Q_INVOKABLE void refresh();

public Q_SLOTS:
    void recordThreat(const QString &title, const QString &details);

Q_SIGNALS:
    void statusChanged();
    void statsChanged();
    void privacyChanged();
    void threatChanged();
    void securityAlertReceived(const QString &title, const QString &details);

private Q_SLOTS:
    void pollStatus();

private:
    bool m_active{false};
    QString m_ssid{QStringLiteral("Hotspot-Shared")};
    int m_clientCount{0};
    qulonglong m_rxBps{0};
    qulonglong m_txBps{0};
    qulonglong m_lastRxBytes{0};
    qulonglong m_lastTxBytes{0};
    qint64 m_lastPollTime{0};
    bool m_privacyActive{false};
    int m_threatCount{0};
    QString m_lastThreat;

    QTimer *m_timer{nullptr};
};
