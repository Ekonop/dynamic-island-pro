#pragma once

#include <QObject>
#include <QTimer>
#include <qqmlintegration.h>

/**
 * Pomodoro Focus & Productivity Engine:
 * - Work (25m), Short Break (5m), Long Break (15m)
 * - Automatic cycle progression & round counter
 * - Notification triggers & chime sounds
 */
class PomodoroTimer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString mode READ mode NOTIFY changed)
    Q_PROPERTY(bool running READ running NOTIFY changed)
    Q_PROPERTY(bool paused READ paused NOTIFY changed)
    Q_PROPERTY(int remainingSeconds READ remainingSeconds NOTIFY changed)
    Q_PROPERTY(int totalSeconds READ totalSeconds NOTIFY changed)
    Q_PROPERTY(qreal progress READ progress NOTIFY changed)
    Q_PROPERTY(QString formattedTime READ formattedTime NOTIFY changed)
    Q_PROPERTY(int currentRound READ currentRound NOTIFY changed)
    Q_PROPERTY(int totalRounds READ totalRounds CONSTANT)
    Q_PROPERTY(int completedToday READ completedToday NOTIFY changed)
    Q_PROPERTY(int workMinutes READ workMinutes NOTIFY changed)
    Q_PROPERTY(int shortBreakMinutes READ shortBreakMinutes NOTIFY changed)
    Q_PROPERTY(int longBreakMinutes READ longBreakMinutes NOTIFY changed)

public:
    explicit PomodoroTimer(QObject *parent = nullptr);
    ~PomodoroTimer() override = default;

    int workMinutes() const { return m_workMinutes; }
    int shortBreakMinutes() const { return m_shortBreakMinutes; }
    int longBreakMinutes() const { return m_longBreakMinutes; }

    QString mode() const { return m_mode; } // "work", "shortBreak", "longBreak"
    bool running() const { return m_running; }
    bool paused() const { return m_paused; }
    int remainingSeconds() const { return m_remainingSeconds; }
    int totalSeconds() const { return m_totalSeconds; }
    qreal progress() const;
    QString formattedTime() const;
    int currentRound() const { return m_currentRound; }
    int totalRounds() const { return 4; }
    int completedToday() const { return m_completedToday; }

    Q_INVOKABLE void start();
    Q_INVOKABLE void pause();
    Q_INVOKABLE void resume();
    Q_INVOKABLE void skip();
    Q_INVOKABLE void reset();
    Q_INVOKABLE void setDurations(int workMinutes, int shortBreakMinutes, int longBreakMinutes);

Q_SIGNALS:
    void changed();
    void phaseCompleted(const QString &previousMode);

private Q_SLOTS:
    void tick();

private:
    void switchMode(const QString &newMode);

    QTimer m_timer;
    QString m_mode = QStringLiteral("work");
    bool m_running = false;
    bool m_paused = false;

    int m_workMinutes = 25;
    int m_shortBreakMinutes = 5;
    int m_longBreakMinutes = 15;

    int m_totalSeconds = 25 * 60;
    int m_remainingSeconds = 25 * 60;
    int m_currentRound = 1;
    int m_completedToday = 0;
};
