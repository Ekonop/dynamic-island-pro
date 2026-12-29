#pragma once

#include <QJsonObject>
#include <QObject>
#include <QString>
#include <QTimer>
#include <functional>
#include <qqmlintegration.h>

class QNetworkAccessManager;

// Live state of the Hotspot Hub AP, its clients and the privacy shield.
class HotspotWatcher : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool active READ isActive NOTIFY statusChanged)
    Q_PROPERTY(QString ssid READ ssid NOTIFY statusChanged)
    Q_PROPERTY(QString uplink READ uplink NOTIFY statusChanged)
    Q_PROPERTY(int clientCount READ clientCount NOTIFY statusChanged)
    Q_PROPERTY(int leaseCount READ leaseCount NOTIFY statusChanged)
    Q_PROPERTY(qulonglong rxBps READ rxBps NOTIFY statsChanged)
    Q_PROPERTY(qulonglong txBps READ txBps NOTIFY statsChanged)
    Q_PROPERTY(QString rxText READ rxText NOTIFY statsChanged)
    Q_PROPERTY(QString txText READ txText NOTIFY statsChanged)
    Q_PROPERTY(QString speedFormatted READ speedFormatted NOTIFY statsChanged)
    Q_PROPERTY(bool hubReachable READ hubReachable NOTIFY hubChanged)
    Q_PROPERTY(bool privacyActive READ isPrivacyActive NOTIFY privacyChanged)
    Q_PROPERTY(bool vpnActive READ vpnActive NOTIFY privacyChanged)
    Q_PROPERTY(bool dohActive READ dohActive NOTIFY privacyChanged)
    Q_PROPERTY(bool trackerBlocking READ trackerBlocking NOTIFY privacyChanged)
    Q_PROPERTY(int blockedDomains READ blockedDomains NOTIFY privacyChanged)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(QString lastAction READ lastAction NOTIFY lastActionChanged)
    Q_PROPERTY(int threatCount READ threatCount NOTIFY threatChanged)
    Q_PROPERTY(QString lastThreat READ lastThreat NOTIFY threatChanged)

public:
    explicit HotspotWatcher(QObject *parent = nullptr);
    ~HotspotWatcher() override = default;

    bool isActive() const { return m_active; }
    QString ssid() const { return m_ssid; }
    QString uplink() const { return m_uplink; }
    int clientCount() const { return m_clientCount; }
    int leaseCount() const { return m_leaseCount; }
    qulonglong rxBps() const { return m_rxBps; }
    qulonglong txBps() const { return m_txBps; }
    QString rxText() const { return formatRate(m_rxBps); }
    QString txText() const { return formatRate(m_txBps); }
    QString speedFormatted() const;
    bool hubReachable() const { return m_hubReachable; }
    bool isPrivacyActive() const { return m_privacyActive; }
    bool vpnActive() const { return m_vpnActive; }
    bool dohActive() const { return m_dohActive; }
    bool trackerBlocking() const { return m_trackerBlocking; }
    int blockedDomains() const { return m_blockedDomains; }
    bool busy() const { return m_busy; }
    QString lastAction() const { return m_lastAction; }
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
    void hubChanged();
    void privacyChanged();
    void busyChanged();
    void lastActionChanged();
    void threatChanged();
    void securityAlertReceived(const QString &title, const QString &details);

private Q_SLOTS:
    void pollLink();
    void pollThroughput();
    void pollClients();
    void pollHub();
    void pollEnvironment();

private:
    static QString formatRate(qulonglong bitsPerSecond);
    void runAsync(const QString &program, const QStringList &args,
                  const std::function<void(int, const QString &)> &done);
    void applyPrivacyStatus(const QJsonObject &status);
    void setBusy(bool busy);
    void setLastAction(const QString &text);

    QTimer m_linkTimer;
    QTimer m_statsTimer;
    QTimer m_clientTimer;
    QTimer m_hubTimer;
    QTimer m_envTimer;

    QNetworkAccessManager *m_net{nullptr};
    bool m_hubPending{false};
    bool m_clientPending{false};
    bool m_hubReachable{false};

    bool m_active{false};
    QString m_ssid{QStringLiteral("Hotspot")};
    QString m_uplink;
    int m_clientCount{0};
    int m_leaseCount{0};
    qulonglong m_rxBps{0};
    qulonglong m_txBps{0};
    qulonglong m_lastRxBytes{0};
    qulonglong m_lastTxBytes{0};
    qint64 m_lastPollTime{0};

    bool m_privacyActive{false};
    bool m_vpnActive{false};
    bool m_dohActive{false};
    bool m_trackerBlocking{false};
    int m_blockedDomains{0};
    bool m_busy{false};
    QString m_lastAction;

    int m_threatCount{0};
    QString m_lastThreat;
};
