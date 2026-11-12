#include <QTest>
#include <QSignalSpy>
#include "pomodorotimer.h"

class tst_Pomodoro : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void testInitialState();
    void testStartPauseReset();
    void testSkip();
    void testDurationChanges();
};

void tst_Pomodoro::testInitialState()
{
    PomodoroTimer pomo;
    QCOMPARE(pomo.mode(), QStringLiteral("work"));
    QCOMPARE(pomo.running(), false);
    QCOMPARE(pomo.remainingSeconds(), 25 * 60);
    QCOMPARE(pomo.formattedTime(), QStringLiteral("25:00"));
}

void tst_Pomodoro::testStartPauseReset()
{
    PomodoroTimer pomo;
    pomo.start();
    QCOMPARE(pomo.running(), true);
    QCOMPARE(pomo.paused(), false);

    pomo.pause();
    QCOMPARE(pomo.paused(), true);

    pomo.reset();
    QCOMPARE(pomo.remainingSeconds(), 25 * 60);
    QCOMPARE(pomo.running(), false);
    QCOMPARE(pomo.paused(), false);
}

void tst_Pomodoro::testSkip()
{
    PomodoroTimer pomo;
    QCOMPARE(pomo.mode(), QStringLiteral("work"));

    // Skipping from work transitions to shortBreak
    pomo.skip();
    QCOMPARE(pomo.mode(), QStringLiteral("shortBreak"));
    QCOMPARE(pomo.remainingSeconds(), 5 * 60);
    QCOMPARE(pomo.formattedTime(), QStringLiteral("05:00"));
}

void tst_Pomodoro::testDurationChanges()
{
    PomodoroTimer pomo;
    pomo.setDurations(30, 7, 20);
    QCOMPARE(pomo.totalSeconds(), 30 * 60);
    QCOMPARE(pomo.remainingSeconds(), 30 * 60);
}

QTEST_MAIN(tst_Pomodoro)
#include "tst_pomodoro.moc"
