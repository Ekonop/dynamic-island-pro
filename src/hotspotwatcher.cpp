#include "hotspotwatcher.h"

#include <QDateTime>
#include <QDesktopServices>
#include <QFile>
#include <QJsonDocument>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QProcess>
#include <QRegularExpression>
#include <QTextStream>
#include <QUrl>

namespace {
constexpr auto kLeaseFile = "/var/lib/NetworkManager/dnsmasq-ap0.leases";
constexpr auto kDisabledFlag = "/run/hotspot-hub-disabled";
constexpr auto kHubStatusUrl = "http://127.0.0.1:9090/api/privacy/status";
constexpr auto kHubToggleUrl = "http://127.0.0.1:9090/api/privacy/toggle";
} // namespace

HotspotWatcher::HotspotWatcher(QObject *parent)
    : QObject(parent)
    , m_net(new QNetworkAccessManager(this))
{
    m_linkTimer.setInterval(1500);
    connect(&m_linkTimer, &QTimer::timeout, this, &HotspotWatcher::pollLink);
    m_linkTimer.start();

    m_statsTimer.setInterval(1500);
    connect(&m_statsTimer, &QTimer::timeout, this, &HotspotWatcher::pollThroughput);
    m_statsTimer.start();

    m_clientTimer.setInterval(5000);
    connect(&m_clientTimer, &QTimer::timeout, this, &HotspotWatcher::pollClients);
    m_clientTimer.start();

    m_hubTimer.setInterval(5000);
    connect(&m_hubTimer, &QTimer::timeout, this, &HotspotWatcher::pollHub);
    m_hubTimer.start();

    m_envTimer.setInterval(30000);
    connect(&m_envTimer, &QTimer::timeout, this, &HotspotWatcher::pollEnvironment);
    m_envTimer.start();

    pollLink();
    pollThroughput();
    pollClients();
    pollHub();
    pollEnvironment();
}

QString HotspotWatcher::formatRate(qulonglong bitsPerSecond)
{
    const double bytes = bitsPerSecond / 8.0;
    if (bytes < 1024.0)
        return QString::number(bytes, 'f', 0) + QStringLiteral(" B/s");
    if (bytes < 1024.0 * 1024.0)
        return QString::number(bytes / 1024.0, 'f', 1) + QStringLiteral(" KB/s");
    return QString::number(bytes / (1024.0 * 1024.0), 'f', 1) + QStringLiteral(" MB/s");
}

QString HotspotWatcher::speedFormatted() const
{
    return QStringLiteral("↓ %1  ↑ %2").arg(rxText(), txText());
}

void HotspotWatcher::refresh()
{
    pollLink();
    pollThroughput();
    pollClients();
    pollHub();
    pollEnvironment();
}

void HotspotWatcher::openDashboard()
{
    QDesktopServices::openUrl(QUrl(QStringLiteral("http://localhost:9090")));
}

void HotspotWatcher::runAsync(const QString &program, const QStringList &args,
                              const std::function<void(int, const QString &)> &done)
{
    auto *proc = new QProcess(this);
    connect(proc, qOverload<int, QProcess::ExitStatus>(&QProcess::finished), this,
            [proc, done](int code, QProcess::ExitStatus) {
        const QString out = QString::fromUtf8(proc->readAllStandardOutput());
        done(code, out);
        proc->deleteLater();
    });
    connect(proc, &QProcess::errorOccurred, this, [proc, done](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart) {
            done(-1, QString());
            proc->deleteLater();
        }
    });
    proc->start(program, args);
}

void HotspotWatcher::setBusy(bool busy)
{
    if (m_busy == busy)
        return;
    m_busy = busy;
    Q_EMIT busyChanged();
}

void HotspotWatcher::setLastAction(const QString &text)
{
    if (m_lastAction == text)
        return;
    m_lastAction = text;
    Q_EMIT lastActionChanged();
}

void HotspotWatcher::pollLink()
{
    bool activeNow = false;
    QFile apOper(QStringLiteral("/sys/class/net/ap0/operstate"));
    if (apOper.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QString state = QTextStream(&apOper).readLine().trimmed();
        activeNow = state == QStringLiteral("up") || state == QStringLiteral("unknown");
    }
    if (QFile::exists(QString::fromLatin1(kDisabledFlag)))
        activeNow = false;

    if (activeNow != m_active) {
        m_active = activeNow;
        Q_EMIT statusChanged();
    }
}

void HotspotWatcher::pollThroughput()
{
    qulonglong curRx = 0;
    qulonglong curTx = 0;

    QFile netDev(QStringLiteral("/proc/net/dev"));
    if (netDev.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList lines = QString::fromUtf8(netDev.readAll()).split(QLatin1Char('\n'));
        for (const QString &line : lines) {
            if (!line.contains(QStringLiteral("ap0:")))
                continue;
            const QStringList parts = line.split(QRegularExpression(QStringLiteral("\\s+")),
                                                 Qt::SkipEmptyParts);
            if (parts.size() >= 10) {
                curRx = parts[1].toULongLong();
                curTx = parts[9].toULongLong();
            }
            break;
        }
    }

    const qint64 now = QDateTime::currentMSecsSinceEpoch();
    qulonglong rxBps = 0;
    qulonglong txBps = 0;
    if (m_lastPollTime > 0 && now > m_lastPollTime && curRx >= m_lastRxBytes
        && curTx >= m_lastTxBytes) {
        const double dtSec = (now - m_lastPollTime) / 1000.0;
        if (dtSec > 0.1) {
            rxBps = static_cast<qulonglong>(((curRx - m_lastRxBytes) / dtSec) * 8.0);
            txBps = static_cast<qulonglong>(((curTx - m_lastTxBytes) / dtSec) * 8.0);
        }
    }
    if (rxBps != m_rxBps || txBps != m_txBps) {
        m_rxBps = rxBps;
        m_txBps = txBps;
        Q_EMIT statsChanged();
    }
    m_lastRxBytes = curRx;
    m_lastTxBytes = curTx;
    m_lastPollTime = now;
}

void HotspotWatcher::pollClients()
{
    if (!m_active) {
        if (m_clientCount != 0 || m_leaseCount != 0) {
            m_clientCount = 0;
            m_leaseCount = 0;
            Q_EMIT statusChanged();
        }
        return;
    }
    if (m_clientPending)
        return;
    m_clientPending = true;

    runAsync(QStringLiteral("iw"), {QStringLiteral("dev"), QStringLiteral("ap0"),
                                    QStringLiteral("station"), QStringLiteral("dump")},
             [this](int, const QString &stationsOut) {
                 int stations = 0;
                 const QStringList lines = stationsOut.split(QLatin1Char('\n'));
                 for (const QString &line : lines) {
                     if (line.trimmed().startsWith(QStringLiteral("Station ")))
                         ++stations;
                 }

                 runAsync(QStringLiteral("sudo"), {QStringLiteral("-n"), QStringLiteral("cat"),
                                                   QString::fromLatin1(kLeaseFile)},
                          [this, stations](int code, const QString &leasesOut) {
                              m_clientPending = false;
                              int leases = 0;
                              if (code == 0) {
                                  const QStringList lines = leasesOut.split(QLatin1Char('\n'));
                                  for (const QString &line : lines) {
                                      if (!line.trimmed().isEmpty())
                                          ++leases;
                                  }
                              }
                              const int oldLeases = m_leaseCount;
                              m_leaseCount = leases;
                              const int total = m_active ? qMax(stations, leases) : 0;
                              if (total != m_clientCount || leases != oldLeases) {
                                  m_clientCount = total;
                                  Q_EMIT statusChanged();
                              }
                          });
             });
}

void HotspotWatcher::pollHub()
{
    if (m_hubPending)
        return;
    m_hubPending = true;

    QNetworkRequest request(QUrl(QString::fromLatin1(kHubStatusUrl)));
    request.setTransferTimeout(1500);
    QNetworkReply *reply = m_net->get(request);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        m_hubPending = false;
        const bool reachable = reply->error() == QNetworkReply::NoError;
        if (reachable) {
            const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
            applyPrivacyStatus(obj);
        }
        if (reachable != m_hubReachable) {
            m_hubReachable = reachable;
            Q_EMIT hubChanged();
        }
        reply->deleteLater();
    });
}

void HotspotWatcher::applyPrivacyStatus(const QJsonObject &status)
{
    const bool privacy = status.value(QStringLiteral("enabled")).toBool();
    const bool vpn = status.value(QStringLiteral("vpn_active")).toBool();
    const bool doh = status.value(QStringLiteral("doh_active")).toBool();
    const bool tracker = status.value(QStringLiteral("tracker_blocking_active")).toBool();
    const int domains = status.value(QStringLiteral("blocked_domains_count")).toInt();

    if (privacy == m_privacyActive && vpn == m_vpnActive && doh == m_dohActive
        && tracker == m_trackerBlocking && domains == m_blockedDomains)
        return;
    m_privacyActive = privacy;
    m_vpnActive = vpn;
    m_dohActive = doh;
    m_trackerBlocking = tracker;
    m_blockedDomains = domains;
    Q_EMIT privacyChanged();
}

void HotspotWatcher::togglePrivacy()
{
    if (m_busy)
        return;
    setBusy(true);
    setLastAction(QStringLiteral("Contacting Hotspot Hub…"));

    QNetworkRequest request(QUrl(QString::fromLatin1(kHubToggleUrl)));
    request.setHeader(QNetworkRequest::ContentTypeHeader, QStringLiteral("application/json"));
    request.setTransferTimeout(2500);
    const QByteArray body = QJsonDocument(QJsonObject{{QStringLiteral("enabled"), !m_privacyActive}})
                                .toJson(QJsonDocument::Compact);
    QNetworkReply *reply = m_net->post(request, body);
    connect(reply, &QNetworkReply::finished, this, [this, reply]() {
        setBusy(false);
        if (reply->error() != QNetworkReply::NoError) {
            setLastAction(QStringLiteral("Hotspot Hub is not reachable"));
            reply->deleteLater();
            return;
        }
        const QJsonObject obj = QJsonDocument::fromJson(reply->readAll()).object();
        applyPrivacyStatus(obj);
        setLastAction(m_privacyActive ? QStringLiteral("Privacy mode enabled")
                                      : QStringLiteral("Privacy mode disabled"));
        reply->deleteLater();
    });
}

void HotspotWatcher::pollEnvironment()
{
    runAsync(QStringLiteral("nmcli"),
             {QStringLiteral("-g"), QStringLiteral("802-11-wireless.ssid"),
              QStringLiteral("connection"), QStringLiteral("show"), QStringLiteral("Hotspot-Shared")},
             [this](int code, const QString &out) {
                 const QString value = out.trimmed();
                 if (code == 0 && !value.isEmpty() && value != m_ssid) {
                     m_ssid = value;
                     Q_EMIT statusChanged();
                 }
             });

    runAsync(QStringLiteral("ip"), {QStringLiteral("route"), QStringLiteral("show"),
                                    QStringLiteral("default")},
             [this](int code, const QString &out) {
                 if (code != 0)
                     return;
                 const QRegularExpressionMatch match =
                     QRegularExpression(QStringLiteral("dev\\s+(\\S+)")).match(out);
                 if (!match.hasMatch())
                     return;
                 const QString device = match.captured(1);
                 runAsync(QStringLiteral("nmcli"),
                          {QStringLiteral("-g"), QStringLiteral("GENERAL.CONNECTION"),
                           QStringLiteral("device"), QStringLiteral("show"), device},
                          [this, device](int, const QString &name) {
                              QString uplink = name.trimmed();
                              if (uplink.isEmpty() || uplink == QStringLiteral("--"))
                                  uplink = device;
                              if (uplink != m_uplink) {
                                  m_uplink = uplink;
                                  Q_EMIT statusChanged();
                              }
                          });
             });
}

void HotspotWatcher::recordThreat(const QString &title, const QString &details)
{
    m_threatCount++;
    m_lastThreat = title + QStringLiteral(": ") + details;
    Q_EMIT threatChanged();
    Q_EMIT securityAlertReceived(title, details);
}
