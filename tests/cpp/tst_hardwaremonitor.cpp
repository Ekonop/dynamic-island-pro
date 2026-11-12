#include <QTest>
#include <QSignalSpy>
#include "hardwaremonitor.h"

class tst_HardwareMonitor : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void initTestCase();
    void testBasicTelemetry();
    void testKeepAwake();
    void testActiveMode();
    void testPowerProfilesList();
};

void tst_HardwareMonitor::initTestCase()
{
}

void tst_HardwareMonitor::testBasicTelemetry()
{
    HardwareMonitor mon;
    mon.refresh();

    // CPU usage should be in range 0 - 100
    QVERIFY(mon.cpuUsage() >= 0.0 && mon.cpuUsage() <= 100.0);
    // RAM usage should be non-zero on running system
    QVERIFY(mon.ramPercent() >= 0.0);
    QVERIFY(mon.ramTotalGB() > 0.0);
}

void tst_HardwareMonitor::testKeepAwake()
{
    HardwareMonitor mon;
    QSignalSpy spyKeepAwake(&mon, &HardwareMonitor::keepAwakeChanged);
    QSignalSpy spyProfile(&mon, &HardwareMonitor::powerProfileChanged);

    mon.setKeepAwake(true);
    QCOMPARE(mon.keepAwake(), true);
    QCOMPARE(mon.powerProfile(), QStringLiteral("keep-awake"));
    QCOMPARE(spyKeepAwake.count(), 1);
    QCOMPARE(spyProfile.count(), 1);

    mon.setKeepAwake(false);
    QCOMPARE(mon.keepAwake(), false);
    QCOMPARE(spyKeepAwake.count(), 2);
}

void tst_HardwareMonitor::testActiveMode()
{
    HardwareMonitor mon;
    QSignalSpy spy(&mon, &HardwareMonitor::activeModeChanged);

    mon.setActiveMode(true);
    QCOMPARE(mon.activeMode(), true);
    QCOMPARE(spy.count(), 1);

    mon.setActiveMode(false);
    QCOMPARE(mon.activeMode(), false);
    QCOMPARE(spy.count(), 2);
}

void tst_HardwareMonitor::testPowerProfilesList()
{
    HardwareMonitor mon;
    QStringList profiles = mon.availablePowerProfiles();
    QVERIFY(profiles.contains(QStringLiteral("performance")));
    QVERIFY(profiles.contains(QStringLiteral("balanced")));
    QVERIFY(profiles.contains(QStringLiteral("power-saver")));
    QVERIFY(profiles.contains(QStringLiteral("keep-awake")));
}

QTEST_MAIN(tst_HardwareMonitor)
#include "tst_hardwaremonitor.moc"
