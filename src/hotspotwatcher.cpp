#include "hotspotwatcher.h"

#include <QDateTime>
#include <QDesktopServices>
#include <QFile>
#include <QProcess>
#include <QRegularExpression>
#include <QTextStream>
#include <QUrl>

HotspotWatcher::HotspotWatcher(QObject *parent)
    : QObject(parent)
{
    m_timer = new QTimer(this);
    connect(m_timer, &QTimer::timeout, this, &HotspotWatcher::pollStatus);
    m_timer->start(1500); // 1.5s refresh for responsive throughput
    pollStatus();
}

QString HotspotWatcher::speedFormatted() const
{
    auto fmt = [](qulonglong bps) -> QString {
        double bytes = bps / 8.0;
        if (bytes < 1024) return QString::number(bytes, 'f', 0) + " B/s";
        if (bytes < 1024 * 1024) return QString::number(bytes / 1024.0, 'f', 1) + " KB/s";
        return QString::number(bytes / (1024.0 * 1024.0), 'f', 1) + " MB/s";
    };

    return QStringLiteral("↓ %1  ↑ %2").arg(fmt(m_rxBps), fmt(m_txBps));
}

void HotspotWatcher::refresh()
{
    pollStatus();
}

void HotspotWatcher::openDashboard()
{
    QDesktopServices::openUrl(QUrl(QStringLiteral("http://localhost:9090")));
}

void HotspotWatcher::togglePrivacy()
{
    // Call hotspot-hub or rustnet-hub toggle via QProcess
    bool nextState = !m_privacyActive;
    m_privacyActive = nextState;
    emit privacyChanged();

    // Trigger toggle in background
    QProcess::startDetached(QStringLiteral("python3"),
        QStringList{
            QStringLiteral("-c"),
            QStringLiteral("from core.services import toggle_privacy_mode; toggle_privacy_mode(%1)")
                .arg(nextState ? QStringLiteral("True") : QStringLiteral("False"))
        },
        QStringLiteral("/home/vansh/Projects/hotspot-hub")
    );
}

void HotspotWatcher::recordThreat(const QString &title, const QString &details)
{
    m_threatCount++;
    m_lastThreat = title + QStringLiteral(": ") + details;
    emit threatChanged();
    emit securityAlertReceived(title, details);
}

void HotspotWatcher::pollStatus()
{
    // 1. Check if ap0 interface exists and is up
    bool activeNow = false;
    QFile apOper(QStringLiteral("/sys/class/net/ap0/operstate"));
    if (apOper.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QString state = QTextStream(&apOper).readLine().trimmed();
        activeNow = (state == QStringLiteral("up") || state == QStringLiteral("unknown"));
        apOper.close();
    }

    if (activeNow != m_active) {
        m_active = activeNow;
        emit statusChanged();
    }

    // 2. Client count from dnsmasq leases or arp
    int clientsNow = 0;
    QFile leaseFile(QStringLiteral("/var/lib/NetworkManager/dnsmasq-ap0.leases"));
    if (leaseFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&leaseFile);
        while (!in.atEnd()) {
            QString line = in.readLine().trimmed();
            if (!line.isEmpty()) clientsNow++;
        }
        leaseFile.close();
    } else {
        // Fallback to /proc/net/arp
        QFile arpFile(QStringLiteral("/proc/net/arp"));
        if (arpFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            QTextStream in(&arpFile);
            in.readLine(); // skip header
            while (!in.atEnd()) {
                QString line = in.readLine();
                if (line.contains(QStringLiteral("ap0")) && !line.contains(QStringLiteral("00:00:00:00:00:00"))) {
                    clientsNow++;
                }
            }
            arpFile.close();
        }
    }

    if (clientsNow != m_clientCount) {
        m_clientCount = clientsNow;
        emit statusChanged();
    }

    // 3. Interface throughput from /proc/net/dev
    QFile netDev(QStringLiteral("/proc/net/dev"));
    if (netDev.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QTextStream in(&netDev);
        qulonglong curRx = 0, curTx = 0;
        while (!in.atEnd()) {
            QString line = in.readLine();
            if (line.contains(QStringLiteral("ap0:"))) {
                QStringList parts = line.split(QRegularExpression(QStringLiteral("\\s+")), Qt::SkipEmptyParts);
                if (parts.size() >= 10) {
                    curRx = parts[1].toULongLong();
                    curTx = parts[9].toULongLong();
                    break;
                }
            }
        }
        netDev.close();

        qint64 now = QDateTime::currentMSecsSinceEpoch();
        if (m_lastPollTime > 0 && now > m_lastPollTime) {
            double dtSec = (now - m_lastPollTime) / 1000.0;
            if (curRx >= m_lastRxBytes && curTx >= m_lastTxBytes && dtSec > 0.1) {
                m_rxBps = static_cast<qulonglong>(((curRx - m_lastRxBytes) / dtSec) * 8.0);
                m_txBps = static_cast<qulonglong>(((curTx - m_lastTxBytes) / dtSec) * 8.0);
                emit statsChanged();
            }
        }
        m_lastRxBytes = curRx;
        m_lastTxBytes = curTx;
        m_lastPollTime = now;
    }

    // 4. Privacy Mode check
    bool privNow = QFile::exists(QStringLiteral("/etc/hotspot-hub/adblock.enabled"));
    if (privNow != m_privacyActive) {
        m_privacyActive = privNow;
        emit privacyChanged();
    }
}
