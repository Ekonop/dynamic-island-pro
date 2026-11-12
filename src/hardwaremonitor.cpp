#include "hardwaremonitor.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QProcess>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTextStream>

using namespace Qt::StringLiterals;

HardwareMonitor::HardwareMonitor(QObject *parent)
    : QObject(parent)
{
    m_prevNetTime = QDateTime::currentMSecsSinceEpoch();
    m_prevDiskTime = m_prevNetTime;

    connect(&m_timer, &QTimer::timeout, this, &HardwareMonitor::refresh);
    m_timer.start(5000); // 5-second default idle rate (drops CPU wakeups)

    refresh();
    readPowerProfile();
}

void HardwareMonitor::setActiveMode(bool active)
{
    if (m_activeMode == active) return;
    m_activeMode = active;
    m_timer.setInterval(m_activeMode ? 1000 : 5000);
    Q_EMIT activeModeChanged();
    if (m_activeMode) {
        refresh();
    }
}

void HardwareMonitor::setKeepAwake(bool on)
{
    if (m_keepAwake == on) return;
    m_keepAwake = on;
    Q_EMIT keepAwakeChanged();

    QString keepAwakeCmd = QStandardPaths::findExecutable(u"keep-awake-mode"_s);
    if (keepAwakeCmd.isEmpty()) {
        const QString homeBin = QDir::homePath() + u"/.local/bin/keep-awake-mode"_s;
        if (QFile::exists(homeBin)) {
            keepAwakeCmd = homeBin;
        }
    }

    if (on) {
        m_powerProfile = QStringLiteral("keep-awake");
        Q_EMIT powerProfileChanged();
        if (!keepAwakeCmd.isEmpty()) {
            QProcess::startDetached(keepAwakeCmd, {QStringLiteral("on")});
        }
    } else {
        if (!keepAwakeCmd.isEmpty()) {
            QProcess::startDetached(keepAwakeCmd, {QStringLiteral("off")});
        }
        QDBusInterface pds(QStringLiteral("net.hadess.PowerProfiles"),
                           QStringLiteral("/net/hadess/PowerProfiles"),
                           QStringLiteral("org.freedesktop.DBus.Properties"),
                           QDBusConnection::systemBus());
        if (pds.isValid()) {
            QDBusReply<QDBusVariant> reply = pds.call(u"Get"_s, u"net.hadess.PowerProfiles"_s, u"ActiveProfile"_s);
            if (reply.isValid()) {
                m_powerProfile = reply.value().variant().toString();
                Q_EMIT powerProfileChanged();
            }
        }
    }
}

void HardwareMonitor::refresh()
{
    updateCpu();
    updateMemory();
    updateHwmon();
    updateGpu();
    updateNetwork();
    updateDisk();
    updateBatteryPower();

    // Read Uptime
    QFile uptimeFile(QStringLiteral("/proc/uptime"));
    if (uptimeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        double uptimeSec = uptimeFile.readAll().split(' ').first().toDouble();
        int days = uptimeSec / 86400;
        int hours = (static_cast<int>(uptimeSec) % 86400) / 3600;
        int mins = (static_cast<int>(uptimeSec) % 3600) / 60;
        if (days > 0) {
            m_uptimeFormatted = QStringLiteral("%1d %2h %3m").arg(days).arg(hours).arg(mins);
        } else if (hours > 0) {
            m_uptimeFormatted = QStringLiteral("%1h %2m").arg(hours).arg(mins);
        } else {
            m_uptimeFormatted = QStringLiteral("%1m").arg(mins);
        }
    }

    // Read Load Average & Process Count
    QFile loadFile(QStringLiteral("/proc/loadavg"));
    if (loadFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        QString line = QString::fromUtf8(loadFile.readAll()).trimmed();
        QStringList parts = line.split(QLatin1Char(' '), Qt::SkipEmptyParts);
        if (parts.size() >= 4) {
            m_loadAverage = QStringLiteral("%1, %2, %3").arg(parts[0], parts[1], parts[2]);
            QStringList procs = parts[3].split(QLatin1Char('/'));
            if (procs.size() >= 2) {
                m_processCount = procs[1].toInt();
            }
        }
    }

    Q_EMIT changed();
}

void HardwareMonitor::updateCpu()
{
    QFile file(QStringLiteral("/proc/stat"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    QTextStream in(&file);
    QString line;
    QList<CpuStat> currentCores;
    CpuStat currentTotal;

    while (in.readLineInto(&line)) {
        if (!line.startsWith(u"cpu"_s)) {
            break;
        }

        const QStringList parts = line.split(QRegularExpression(u"\\s+"_s), Qt::SkipEmptyParts);
        if (parts.size() < 5) {
            continue;
        }

        qulonglong user = parts[1].toULongLong();
        qulonglong nice = parts[2].toULongLong();
        qulonglong system = parts[3].toULongLong();
        qulonglong idle = parts[4].toULongLong();
        qulonglong iowait = parts.size() > 5 ? parts[5].toULongLong() : 0;
        qulonglong irq = parts.size() > 6 ? parts[6].toULongLong() : 0;
        qulonglong softirq = parts.size() > 7 ? parts[7].toULongLong() : 0;
        qulonglong steal = parts.size() > 8 ? parts[8].toULongLong() : 0;

        qulonglong totalIdle = idle + iowait;
        qulonglong totalNonIdle = user + nice + system + irq + softirq + steal;
        qulonglong total = totalIdle + totalNonIdle;

        if (parts[0] == u"cpu"_s) {
            currentTotal.total = total;
            currentTotal.idle = totalIdle;
        } else {
            CpuStat core;
            core.total = total;
            core.idle = totalIdle;
            currentCores.append(core);
        }
    }

    if (m_prevTotalCpu.total > 0 && currentTotal.total > m_prevTotalCpu.total) {
        qulonglong totalDiff = currentTotal.total - m_prevTotalCpu.total;
        qulonglong idleDiff = currentTotal.idle - m_prevTotalCpu.idle;
        m_cpuUsage = qBound(0.0, 100.0 * (1.0 - (static_cast<qreal>(idleDiff) / totalDiff)), 100.0);
    }
    m_prevTotalCpu = currentTotal;

    QVariantList coreUsageList;
    for (int i = 0; i < currentCores.size(); ++i) {
        qreal usage = 0.0;
        if (i < m_prevCoreCpus.size() && currentCores[i].total > m_prevCoreCpus[i].total) {
            qulonglong totalDiff = currentCores[i].total - m_prevCoreCpus[i].total;
            qulonglong idleDiff = currentCores[i].idle - m_prevCoreCpus[i].idle;
            usage = qBound(0.0, 100.0 * (1.0 - (static_cast<qreal>(idleDiff) / totalDiff)), 100.0);
        }
        coreUsageList.append(std::round(usage));
    }
    m_cpuCores = coreUsageList;
    m_prevCoreCpus = currentCores;

    // CPU Frequency
    QFile freqFile(QStringLiteral("/sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq"));
    if (freqFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        m_cpuFreqMHz = freqFile.readAll().trimmed().toInt() / 1000;
    }
}

void HardwareMonitor::updateMemory()
{
    QFile file(QStringLiteral("/proc/meminfo"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    QTextStream in(&file);
    QString line;
    qulonglong totalKb = 0;
    qulonglong availableKb = 0;
    qulonglong swapTotalKb = 0;
    qulonglong swapFreeKb = 0;

    while (in.readLineInto(&line)) {
        if (line.startsWith(u"MemTotal:"_s)) {
            totalKb = line.split(QRegularExpression(u"\\s+"_s))[1].toULongLong();
        } else if (line.startsWith(u"MemAvailable:"_s)) {
            availableKb = line.split(QRegularExpression(u"\\s+"_s))[1].toULongLong();
        } else if (line.startsWith(u"SwapTotal:"_s)) {
            swapTotalKb = line.split(QRegularExpression(u"\\s+"_s))[1].toULongLong();
        } else if (line.startsWith(u"SwapFree:"_s)) {
            swapFreeKb = line.split(QRegularExpression(u"\\s+"_s))[1].toULongLong();
        }
    }

    if (totalKb > 0) {
        m_ramTotalGB = std::round((totalKb / (1024.0 * 1024.0)) * 10.0) / 10.0;
        qulonglong usedKb = (totalKb > availableKb) ? (totalKb - availableKb) : 0;
        m_ramUsedGB = std::round((usedKb / (1024.0 * 1024.0)) * 10.0) / 10.0;
        m_ramPercent = std::round((static_cast<qreal>(usedKb) / totalKb) * 100.0);
    }

    if (swapTotalKb > 0) {
        m_swapTotalGB = std::round((swapTotalKb / (1024.0 * 1024.0)) * 10.0) / 10.0;
        qulonglong usedSwapKb = (swapTotalKb > swapFreeKb) ? (swapTotalKb - swapFreeKb) : 0;
        m_swapUsedGB = std::round((usedSwapKb / (1024.0 * 1024.0)) * 10.0) / 10.0;
        m_swapPercent = std::round((static_cast<qreal>(usedSwapKb) / swapTotalKb) * 100.0);
    } else {
        m_swapTotalGB = 0;
        m_swapUsedGB = 0;
        m_swapPercent = 0;
    }
}

void HardwareMonitor::updateHwmon()
{
    // Search for CPU temperature across hwmon
    QDir hwmonDir(QStringLiteral("/sys/class/hwmon"));
    const QStringList entries = hwmonDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    qreal maxCpuTemp = 0;

    for (const QString &entry : entries) {
        const QString path = hwmonDir.filePath(entry);
        QFile nameFile(path + u"/name"_s);
        QString driverName;
        if (nameFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            driverName = nameFile.readAll().trimmed();
        }

        // Common CPU thermal drivers on Linux: coretemp, k10temp, zenpower, cpu_thermal
        if (driverName.contains(u"coretemp"_s) || driverName.contains(u"k10temp"_s) ||
            driverName.contains(u"zenpower"_s) || driverName.contains(u"cpu"_s)) {
            QFile tempFile(path + u"/temp1_input"_s);
            if (tempFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                qreal temp = tempFile.readAll().trimmed().toDouble() / 1000.0;
                if (temp > maxCpuTemp) {
                    maxCpuTemp = temp;
                }
            }
        }
    }

    if (maxCpuTemp > 0) {
        m_cpuTemp = std::round(maxCpuTemp);
    } else {
        // Fallback thermal_zone
        QFile tzFile(QStringLiteral("/sys/class/thermal/thermal_zone0/temp"));
        if (tzFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            m_cpuTemp = std::round(tzFile.readAll().trimmed().toDouble() / 1000.0);
        }
    }
}

void HardwareMonitor::updateGpu()
{
    // Check AMD / Intel / Nouveau drm card
    QDir drmDir(QStringLiteral("/sys/class/drm"));
    const QStringList cards = drmDir.entryList({QStringLiteral("card*")}, QDir::Dirs | QDir::NoDotAndDotDot);

    for (const QString &card : cards) {
        if (card.contains(u"-"_s)) continue; // ignore connectors like card0-DP-1

        const QString devPath = drmDir.filePath(card) + u"/device"_s;
        
        // Prevent waking sleeping discrete GPU (D3cold power state)
        QFile powerStateFile(devPath + u"/power/runtime_status"_s);
        if (powerStateFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            QString status = powerStateFile.readAll().trimmed();
            if (status == u"suspended"_s) {
                m_gpuUsage = 0;
                continue;
            }
        }

        QFile busyFile(devPath + u"/gpu_busy_percent"_s);
        if (busyFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            m_gpuUsage = busyFile.readAll().trimmed().toDouble();
            
            // Check VRAM
            QFile vramUsedFile(devPath + u"/mem_info_vram_used"_s);
            QFile vramTotalFile(devPath + u"/mem_info_vram_total"_s);
            if (vramUsedFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                m_gpuVramUsedMB = std::round(vramUsedFile.readAll().trimmed().toDouble() / (1024.0 * 1024.0));
            }
            if (vramTotalFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
                m_gpuVramTotalMB = std::round(vramTotalFile.readAll().trimmed().toDouble() / (1024.0 * 1024.0));
            }
            break;
        }
    }
}

void HardwareMonitor::updateNetwork()
{
    QFile file(QStringLiteral("/proc/net/dev"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    qint64 now = QDateTime::currentMSecsSinceEpoch();
    qint64 timeDiff = now - m_prevNetTime;
    if (timeDiff <= 0) return;

    QTextStream in(&file);
    QString line;
    qulonglong totalRxBytes = 0;
    qulonglong totalTxBytes = 0;

    while (in.readLineInto(&line)) {
        if (!line.contains(u":"_s)) continue;
        const QStringList parts = line.split(u":"_s);
        const QString iface = parts[0].trimmed();
        if (iface == u"lo"_s) continue; // skip loopback

        const QStringList fields = parts[1].split(QRegularExpression(u"\\s+"_s), Qt::SkipEmptyParts);
        if (fields.size() >= 9) {
            totalRxBytes += fields[0].toULongLong();
            totalTxBytes += fields[8].toULongLong();
        }
    }

    if (m_prevNetRxBytes > 0 && totalRxBytes >= m_prevNetRxBytes) {
        qreal rxDiff = totalRxBytes - m_prevNetRxBytes;
        qreal txDiff = totalTxBytes - m_prevNetTxBytes;
        m_netDownloadKbps = (rxDiff * 8.0) / (timeDiff * 1.024); // kbps
        m_netUploadKbps = (txDiff * 8.0) / (timeDiff * 1.024);

        m_netDownloadFormatted = formatSpeed(m_netDownloadKbps);
        m_netUploadFormatted = formatSpeed(m_netUploadKbps);
    }

    m_prevNetRxBytes = totalRxBytes;
    m_prevNetTxBytes = totalTxBytes;
    m_prevNetTime = now;
}

QString HardwareMonitor::formatSpeed(qreal kbps)
{
    qreal kBytesPerSec = kbps / 8.0;
    if (kBytesPerSec >= 1024.0) {
        return QStringLiteral("%1 MB/s").arg(kBytesPerSec / 1024.0, 0, 'f', 1);
    }
    return QStringLiteral("%1 KB/s").arg(std::round(kBytesPerSec));
}

void HardwareMonitor::updateDisk()
{
    QFile file(QStringLiteral("/proc/diskstats"));
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
        return;
    }

    qint64 now = QDateTime::currentMSecsSinceEpoch();
    qint64 timeDiff = now - m_prevDiskTime;
    if (timeDiff <= 0) return;

    QTextStream in(&file);
    QString line;
    qulonglong totalReadSectors = 0;
    qulonglong totalWriteSectors = 0;

    while (in.readLineInto(&line)) {
        const QStringList parts = line.split(QRegularExpression(u"\\s+"_s), Qt::SkipEmptyParts);
        if (parts.size() >= 10) {
            const QString dev = parts[2];
            // Only measure physical whole drives (nvme0n1, sda)
            if (dev.startsWith(u"sd"_s) || dev.startsWith(u"nvme"_s)) {
                if (!dev.contains(u"p"_s) && !dev.contains(QRegularExpression(u"\\d+$"_s))) {
                    totalReadSectors += parts[5].toULongLong();
                    totalWriteSectors += parts[9].toULongLong();
                }
            }
        }
    }

    if (m_prevDiskReadSectors > 0 && totalReadSectors >= m_prevDiskReadSectors) {
        qreal readBytes = (totalReadSectors - m_prevDiskReadSectors) * 512.0;
        qreal writeBytes = (totalWriteSectors - m_prevDiskWriteSectors) * 512.0;
        m_diskReadMbps = std::round((readBytes / (1024.0 * 1024.0)) / (timeDiff / 1000.0) * 10.0) / 10.0;
        m_diskWriteMbps = std::round((writeBytes / (1024.0 * 1024.0)) / (timeDiff / 1000.0) * 10.0) / 10.0;
    }

    m_prevDiskReadSectors = totalReadSectors;
    m_prevDiskWriteSectors = totalWriteSectors;
    m_prevDiskTime = now;
}

void HardwareMonitor::updateBatteryPower()
{
    QDir powerDir(QStringLiteral("/sys/class/power_supply"));
    const QStringList supplies = powerDir.entryList({QStringLiteral("BAT*")}, QDir::Dirs | QDir::NoDotAndDotDot);

    for (const QString &bat : supplies) {
        const QString path = powerDir.filePath(bat);
        QFile powerNow(path + u"/power_now"_s);
        QFile currentNow(path + u"/current_now"_s);
        QFile voltageNow(path + u"/voltage_now"_s);
        QFile statusFile(path + u"/status"_s);

        QString status;
        if (statusFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            status = statusFile.readAll().trimmed();
        }

        qreal watts = 0;
        if (powerNow.open(QIODevice::ReadOnly | QIODevice::Text)) {
            watts = powerNow.readAll().trimmed().toDouble() / 1000000.0;
        } else if (currentNow.open(QIODevice::ReadOnly | QIODevice::Text) &&
                   voltageNow.open(QIODevice::ReadOnly | QIODevice::Text)) {
            qreal currentA = currentNow.readAll().trimmed().toDouble() / 1000000.0;
            qreal voltageV = voltageNow.readAll().trimmed().toDouble() / 1000000.0;
            watts = currentA * voltageV;
        }

        if (status == u"Discharging"_s) {
            watts = -watts;
        }
        m_batteryWatts = std::round(watts * 10.0) / 10.0;
        break;
    }
}

void HardwareMonitor::readPowerProfile()
{
    QDBusInterface pds(QStringLiteral("net.hadess.PowerProfiles"),
                       QStringLiteral("/net/hadess/PowerProfiles"),
                       QStringLiteral("org.freedesktop.DBus.Properties"),
                       QDBusConnection::systemBus());
    if (pds.isValid()) {
        QDBusReply<QDBusVariant> reply = pds.call(u"Get"_s, u"net.hadess.PowerProfiles"_s, u"ActiveProfile"_s);
        if (reply.isValid()) {
            m_powerProfile = reply.value().variant().toString();
            Q_EMIT powerProfileChanged();
        }
    }
}

void HardwareMonitor::setPowerProfile(const QString &profile)
{
    if (profile == u"keep-awake"_s) {
        setKeepAwake(true);
        return;
    }
    if (m_keepAwake) {
        setKeepAwake(false);
    }

    QDBusInterface pds(QStringLiteral("net.hadess.PowerProfiles"),
                       QStringLiteral("/net/hadess/PowerProfiles"),
                       QStringLiteral("org.freedesktop.DBus.Properties"),
                       QDBusConnection::systemBus());
    if (pds.isValid()) {
        pds.call(u"Set"_s, u"net.hadess.PowerProfiles"_s, u"ActiveProfile"_s,
                 QVariant::fromValue(QDBusVariant(profile)));
        m_powerProfile = profile;
        Q_EMIT powerProfileChanged();
    }
}

void HardwareMonitor::killWindow()
{
    // Native KWin killWindow or fallback xkill
    QDBusInterface kwin(QStringLiteral("org.kde.KWin"),
                        QStringLiteral("/KWin"),
                        QStringLiteral("org.kde.KWin"),
                        QDBusConnection::sessionBus());
    if (kwin.isValid()) {
        kwin.call(u"killWindow"_s);
    } else {
        QProcess::startDetached(QStringLiteral("xkill"), {});
    }
}

void HardwareMonitor::restartPlasma()
{
    QProcess::startDetached(QStringLiteral("bash"), {QStringLiteral("-c"), QStringLiteral("kquitapp6 plasmashell || killall plasmashell; sleep 1; kstart plasmashell")});
}

void HardwareMonitor::dropCaches()
{
    QProcess::startDetached(QStringLiteral("pkexec"), {QStringLiteral("bash"), QStringLiteral("-c"), QStringLiteral("sync; echo 3 > /proc/sys/vm/drop_caches")});
}

void HardwareMonitor::lockScreen()
{
    QDBusInterface kscreen(QStringLiteral("org.freedesktop.ScreenSaver"),
                          QStringLiteral("/ScreenSaver"),
                          QStringLiteral("org.freedesktop.ScreenSaver"),
                          QDBusConnection::sessionBus());
    if (kscreen.isValid()) {
        kscreen.call(u"Lock"_s);
    } else {
        QProcess::startDetached(QStringLiteral("loginctl"), {QStringLiteral("lock-session")});
    }
}

void HardwareMonitor::sleepSystem()
{
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("suspend")});
}

void HardwareMonitor::hibernateSystem()
{
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("hibernate")});
}
