#include "pomodorotimer.h"

#include <QProcess>

using namespace Qt::StringLiterals;

PomodoroTimer::PomodoroTimer(QObject *parent)
    : QObject(parent)
{
    connect(&m_timer, &QTimer::timeout, this, &PomodoroTimer::tick);
    m_timer.setInterval(1000);
}

qreal PomodoroTimer::progress() const
{
    if (m_totalSeconds <= 0) return 0.0;
    return qBound(0.0, 1.0 - (static_cast<qreal>(m_remainingSeconds) / m_totalSeconds), 1.0);
}

QString PomodoroTimer::formattedTime() const
{
    int mins = m_remainingSeconds / 60;
    int secs = m_remainingSeconds % 60;
    return QStringLiteral("%1:%2")
        .arg(mins, 2, 10, QChar('0'))
        .arg(secs, 2, 10, QChar('0'));
}

void PomodoroTimer::start()
{
    m_running = true;
    m_paused = false;
    m_timer.start();
    Q_EMIT changed();
}

void PomodoroTimer::pause()
{
    if (!m_running) return;
    m_paused = true;
    m_timer.stop();
    Q_EMIT changed();
}

void PomodoroTimer::resume()
{
    if (!m_running || !m_paused) return;
    m_paused = false;
    m_timer.start();
    Q_EMIT changed();
}

void PomodoroTimer::skip()
{
    if (m_mode == u"work"_s) {
        m_completedToday++;
        if (m_currentRound >= totalRounds()) {
            m_currentRound = 1;
            switchMode(u"longBreak"_s);
        } else {
            m_currentRound++;
            switchMode(u"shortBreak"_s);
        }
    } else {
        switchMode(u"work"_s);
    }
}

void PomodoroTimer::reset()
{
    m_timer.stop();
    m_running = false;
    m_paused = false;
    m_mode = u"work"_s;
    m_totalSeconds = m_workMinutes * 60;
    m_remainingSeconds = m_totalSeconds;
    m_currentRound = 1;
    Q_EMIT changed();
}

void PomodoroTimer::setDurations(int workMinutes, int shortBreakMinutes, int longBreakMinutes)
{
    m_workMinutes = qMax(1, workMinutes);
    m_shortBreakMinutes = qMax(1, shortBreakMinutes);
    m_longBreakMinutes = qMax(1, longBreakMinutes);

    if (!m_running) {
        if (m_mode == u"work"_s) m_totalSeconds = m_workMinutes * 60;
        else if (m_mode == u"shortBreak"_s) m_totalSeconds = m_shortBreakMinutes * 60;
        else m_totalSeconds = m_longBreakMinutes * 60;
        m_remainingSeconds = m_totalSeconds;
        Q_EMIT changed();
    }
}

void PomodoroTimer::switchMode(const QString &newMode)
{
    m_mode = newMode;
    if (m_mode == u"work"_s) {
        m_totalSeconds = m_workMinutes * 60;
    } else if (m_mode == u"shortBreak"_s) {
        m_totalSeconds = m_shortBreakMinutes * 60;
    } else {
        m_totalSeconds = m_longBreakMinutes * 60;
    }
    m_remainingSeconds = m_totalSeconds;
    Q_EMIT changed();
}

void PomodoroTimer::tick()
{
    if (m_remainingSeconds > 0) {
        m_remainingSeconds--;
        Q_EMIT changed();
    }

    if (m_remainingSeconds <= 0) {
        QString prevMode = m_mode;
        // Bell chime via paplay or canberra-gtk-play
        QProcess::startDetached(QStringLiteral("canberra-gtk-play"), {QStringLiteral("-i"), QStringLiteral("complete")});

        Q_EMIT phaseCompleted(prevMode);
        skip();
    }
}
