#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <qqmlintegration.h>

/**
 * Real-time Linux & KDE hardware telemetry:
 * CPU (total %, per-core %, temp, freq), GPU (load %, temp, VRAM),
 * RAM & Swap pressure, Network throughput speedometer (KB/s, MB/s),
 * Disk I/O rates, Battery wattage, and power-profiles-daemon switcher.
 */
class HardwareMonitor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    // CPU
    Q_PROPERTY(qreal cpuUsage READ cpuUsage NOTIFY changed)
    Q_PROPERTY(QVariantList cpuCores READ cpuCores NOTIFY changed)
    Q_PROPERTY(qreal cpuTemp READ cpuTemp NOTIFY changed)
    Q_PROPERTY(int cpuFreqMHz READ cpuFreqMHz NOTIFY changed)

    // GPU
    Q_PROPERTY(qreal gpuUsage READ gpuUsage NOTIFY changed)
    Q_PROPERTY(qreal gpuTemp READ gpuTemp NOTIFY changed)
    Q_PROPERTY(qreal gpuVramUsedMB READ gpuVramUsedMB NOTIFY changed)
    Q_PROPERTY(qreal gpuVramTotalMB READ gpuVramTotalMB NOTIFY changed)

    // Memory & Swap
    Q_PROPERTY(qreal ramUsedGB READ ramUsedGB NOTIFY changed)
    Q_PROPERTY(qreal ramTotalGB READ ramTotalGB NOTIFY changed)
    Q_PROPERTY(qreal ramPercent READ ramPercent NOTIFY changed)
    Q_PROPERTY(qreal swapUsedGB READ swapUsedGB NOTIFY changed)
    Q_PROPERTY(qreal swapTotalGB READ swapTotalGB NOTIFY changed)
    Q_PROPERTY(qreal swapPercent READ swapPercent NOTIFY changed)

    // Network throughput
    Q_PROPERTY(qreal netDownloadKbps READ netDownloadKbps NOTIFY changed)
    Q_PROPERTY(qreal netUploadKbps READ netUploadKbps NOTIFY changed)
    Q_PROPERTY(QString netDownloadFormatted READ netDownloadFormatted NOTIFY changed)
    Q_PROPERTY(QString netUploadFormatted READ netUploadFormatted NOTIFY changed)

    // Disk I/O
    Q_PROPERTY(qreal diskReadMbps READ diskReadMbps NOTIFY changed)
    Q_PROPERTY(qreal diskWriteMbps READ diskWriteMbps NOTIFY changed)

    // Battery Wattage & Power Profiles
    Q_PROPERTY(qreal batteryWatts READ batteryWatts NOTIFY changed)
    Q_PROPERTY(bool keepAwake READ keepAwake WRITE setKeepAwake NOTIFY keepAwakeChanged)
    Q_PROPERTY(QString powerProfile READ powerProfile NOTIFY powerProfileChanged)
    Q_PROPERTY(QStringList availablePowerProfiles READ availablePowerProfiles CONSTANT)
    Q_PROPERTY(bool activeMode READ activeMode WRITE setActiveMode NOTIFY activeModeChanged)

    // Linux System Health & Uptime
    Q_PROPERTY(QString uptimeFormatted READ uptimeFormatted NOTIFY changed)
    Q_PROPERTY(QString loadAverage READ loadAverage NOTIFY changed)
    Q_PROPERTY(int processCount READ processCount NOTIFY changed)

public:
    explicit HardwareMonitor(QObject *parent = nullptr);
    ~HardwareMonitor() override = default;

    bool activeMode() const { return m_activeMode; }
    void setActiveMode(bool active);

    qreal cpuUsage() const { return m_cpuUsage; }
    QVariantList cpuCores() const { return m_cpuCores; }
    qreal cpuTemp() const { return m_cpuTemp; }
    int cpuFreqMHz() const { return m_cpuFreqMHz; }

    qreal gpuUsage() const { return m_gpuUsage; }
    qreal gpuTemp() const { return m_gpuTemp; }
    qreal gpuVramUsedMB() const { return m_gpuVramUsedMB; }
    qreal gpuVramTotalMB() const { return m_gpuVramTotalMB; }

    qreal ramUsedGB() const { return m_ramUsedGB; }
    qreal ramTotalGB() const { return m_ramTotalGB; }
    qreal ramPercent() const { return m_ramPercent; }
    qreal swapUsedGB() const { return m_swapUsedGB; }
    qreal swapTotalGB() const { return m_swapTotalGB; }
    qreal swapPercent() const { return m_swapPercent; }

    qreal netDownloadKbps() const { return m_netDownloadKbps; }
    qreal netUploadKbps() const { return m_netUploadKbps; }
    QString netDownloadFormatted() const { return m_netDownloadFormatted; }
    QString netUploadFormatted() const { return m_netUploadFormatted; }

    qreal diskReadMbps() const { return m_diskReadMbps; }
    qreal diskWriteMbps() const { return m_diskWriteMbps; }

    qreal batteryWatts() const { return m_batteryWatts; }
    bool keepAwake() const { return m_keepAwake; }
    void setKeepAwake(bool on);
    QString powerProfile() const { return m_powerProfile; }
    QStringList availablePowerProfiles() const { return { QStringLiteral("performance"), QStringLiteral("balanced"), QStringLiteral("power-saver"), QStringLiteral("keep-awake") }; }

    QString uptimeFormatted() const { return m_uptimeFormatted; }
    QString loadAverage() const { return m_loadAverage; }
    int processCount() const { return m_processCount; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setPowerProfile(const QString &profile);

    // Quick System & Plasma Actions
    Q_INVOKABLE void killWindow();
    Q_INVOKABLE void restartPlasma();
    Q_INVOKABLE void dropCaches();
    Q_INVOKABLE void lockScreen();
    Q_INVOKABLE void sleepSystem();
    Q_INVOKABLE void hibernateSystem();

Q_SIGNALS:
    void changed();
    void powerProfileChanged();
    void keepAwakeChanged();
    void activeModeChanged();

private:
    struct CpuStat {
        qulonglong total = 0;
        qulonglong idle = 0;
    };

    void updateCpu();
    void updateMemory();
    void updateHwmon();
    void updateGpu();
    void updateNetwork();
    void updateDisk();
    void updateBatteryPower();
    void readPowerProfile();

    static QString formatSpeed(qreal kbps);

    QTimer m_timer;
    CpuStat m_prevTotalCpu;
    QList<CpuStat> m_prevCoreCpus;

    qulonglong m_prevNetRxBytes = 0;
    qulonglong m_prevNetTxBytes = 0;
    qint64 m_prevNetTime = 0;

    qulonglong m_prevDiskReadSectors = 0;
    qulonglong m_prevDiskWriteSectors = 0;
    qint64 m_prevDiskTime = 0;

    qreal m_cpuUsage = 0;
    QVariantList m_cpuCores;
    qreal m_cpuTemp = 0;
    int m_cpuFreqMHz = 0;

    qreal m_gpuUsage = 0;
    qreal m_gpuTemp = 0;
    qreal m_gpuVramUsedMB = 0;
    qreal m_gpuVramTotalMB = 0;

    qreal m_ramUsedGB = 0;
    qreal m_ramTotalGB = 0;
    qreal m_ramPercent = 0;
    qreal m_swapUsedGB = 0;
    qreal m_swapTotalGB = 0;
    qreal m_swapPercent = 0;

    qreal m_netDownloadKbps = 0;
    qreal m_netUploadKbps = 0;
    QString m_netDownloadFormatted;
    QString m_netUploadFormatted;

    qreal m_diskReadMbps = 0;
    qreal m_diskWriteMbps = 0;

    qreal m_batteryWatts = 0;
    bool m_keepAwake = false;
    bool m_activeMode = false;
    QString m_powerProfile = QStringLiteral("balanced");

    QString m_uptimeFormatted;
    QString m_loadAverage;
    int m_processCount = 0;
};
