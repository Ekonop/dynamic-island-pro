#include "displaycontrol.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QProcess>

using namespace Qt::StringLiterals;

DisplayControl::DisplayControl(QObject *parent)
    : QObject(parent)
{
    // Connect to KDE brightness signals
    QDBusConnection::sessionBus().connect(
        QStringLiteral("org.kde.Solid.PowerManagement"),
        QStringLiteral("/org/kde/Solid/PowerManagement/Actions/BrightnessControl"),
        QStringLiteral("org.kde.Solid.PowerManagement.Actions.BrightnessControl"),
        QStringLiteral("brightnessChanged"),
        this,
        SLOT(onKdeBrightnessChanged(int)));

    connect(&m_pollTimer, &QTimer::timeout, this, &DisplayControl::refresh);
    m_pollTimer.start(5000);

    refresh();
}

void DisplayControl::refresh()
{
    readBrightness();
    readNightLight();
}

void DisplayControl::readBrightness()
{
    QDBusInterface iface(QStringLiteral("org.kde.Solid.PowerManagement"),
                         QStringLiteral("/org/kde/Solid/PowerManagement/Actions/BrightnessControl"),
                         QStringLiteral("org.kde.Solid.PowerManagement.Actions.BrightnessControl"),
                         QDBusConnection::sessionBus());
    if (iface.isValid()) {
        QDBusReply<int> maxReply = iface.call(u"brightnessMax"_s);
        if (maxReply.isValid() && maxReply.value() > 0) {
            m_maxBrightness = maxReply.value();
        }
        QDBusReply<int> curReply = iface.call(u"brightness"_s);
        if (curReply.isValid()) {
            int curVal = curReply.value();
            int pct = (m_maxBrightness > 0) ? std::round((curVal * 100.0) / m_maxBrightness) : curVal;
            if (m_brightness != pct) {
                m_brightness = pct;
                Q_EMIT brightnessChanged(m_brightness);
            }
        }
    }
}

void DisplayControl::onKdeBrightnessChanged(int value)
{
    int pct = (m_maxBrightness > 0) ? std::round((value * 100.0) / m_maxBrightness) : value;
    if (m_brightness != pct) {
        m_brightness = pct;
        Q_EMIT brightnessChanged(m_brightness);
    }
}

void DisplayControl::setBrightness(int percent)
{
    percent = qBound(5, percent, 100);
    m_brightness = percent;
    Q_EMIT brightnessChanged(m_brightness);

    // Primary: Call KDE Solid setBrightness (normal with visual feedback or fallback silent)
    QDBusInterface iface(QStringLiteral("org.kde.Solid.PowerManagement"),
                         QStringLiteral("/org/kde/Solid/PowerManagement/Actions/BrightnessControl"),
                         QStringLiteral("org.kde.Solid.PowerManagement.Actions.BrightnessControl"),
                         QDBusConnection::sessionBus());
    if (iface.isValid()) {
        int targetVal = (m_maxBrightness > 0) ? std::round((percent * m_maxBrightness) / 100.0) : percent;
        iface.call(u"setBrightness"_s, targetVal);
    }

    // Direct Wayland ScreenBrightness interface (PowerDevil 6)
    QDBusInterface screenIface(QStringLiteral("org.kde.ScreenBrightness"),
                               QStringLiteral("/org/kde/ScreenBrightness/display0"),
                               QStringLiteral("org.kde.ScreenBrightness.Display"),
                               QDBusConnection::sessionBus());
    if (screenIface.isValid()) {
        int targetVal = std::round(percent * 100.0);
        screenIface.call(u"SetBrightness"_s, targetVal, static_cast<uint>(0));
    }
}

void DisplayControl::readNightLight()
{
    QDBusInterface kwinNight(QStringLiteral("org.kde.KWin"),
                            QStringLiteral("/org/kde/KWin/NightLight"),
                            QStringLiteral("org.kde.KWin.NightLight"),
                            QDBusConnection::sessionBus());
    if (kwinNight.isValid()) {
        m_nightLightAvailable = kwinNight.property("available").toBool();
        m_nightLightRunning = kwinNight.property("running").toBool();
        uint curTemp = kwinNight.property("currentTemperature").toUInt();
        if (curTemp > 0) {
            m_nightLightTemperature = curTemp;
        }
        Q_EMIT nightLightChanged();
    }
}

void DisplayControl::toggleNightLight()
{
    QDBusInterface kwinNight(QStringLiteral("org.kde.KWin"),
                            QStringLiteral("/org/kde/KWin/NightLight"),
                            QStringLiteral("org.kde.KWin.NightLight"),
                            QDBusConnection::sessionBus());
    if (kwinNight.isValid()) {
        if (m_nightLightRunning) {
            // Inhibit
            QDBusReply<uint> reply = kwinNight.call(u"inhibit"_s);
            if (reply.isValid()) {
                m_inhibitCookie = reply.value();
                m_nightLightRunning = false;
            }
        } else {
            // Uninhibit or preview
            if (m_inhibitCookie > 0) {
                kwinNight.call(u"uninhibit"_s, m_inhibitCookie);
                m_inhibitCookie = 0;
            } else {
                kwinNight.call(u"preview"_s, static_cast<uint>(m_nightLightTemperature));
            }
            m_nightLightRunning = true;
        }
        Q_EMIT nightLightChanged();
    }
}

void DisplayControl::setNightLightTemperature(int kelvin)
{
    kelvin = qBound(2500, kelvin, 6500);
    m_nightLightTemperature = kelvin;
    Q_EMIT nightLightChanged();

    // 1. Live preview on KWin
    QDBusInterface kwinNight(QStringLiteral("org.kde.KWin"),
                            QStringLiteral("/org/kde/KWin/NightLight"),
                            QStringLiteral("org.kde.KWin.NightLight"),
                            QDBusConnection::sessionBus());
    if (kwinNight.isValid()) {
        kwinNight.call(u"preview"_s, static_cast<uint>(kelvin));
    }

    // 2. Persist to kwinrc so it remains when preview ends or on next cycle
    QProcess::startDetached(QStringLiteral("kwriteconfig6"), {
        QStringLiteral("--file"), QStringLiteral("kwinrc"),
        QStringLiteral("--group"), QStringLiteral("NightColor"),
        QStringLiteral("--key"), QStringLiteral("NightTemperature"),
        QString::number(kelvin)
    });
}

void DisplayControl::captureArea()
{
    QProcess::startDetached(QStringLiteral("spectacle"), {QStringLiteral("-r"), QStringLiteral("-b")});
}

void DisplayControl::captureWindow()
{
    QProcess::startDetached(QStringLiteral("spectacle"), {QStringLiteral("-a"), QStringLiteral("-b")});
}

void DisplayControl::captureFullscreen()
{
    QProcess::startDetached(QStringLiteral("spectacle"), {QStringLiteral("-f"), QStringLiteral("-b")});
}

void DisplayControl::recordScreen()
{
    QProcess::startDetached(QStringLiteral("spectacle"), {QStringLiteral("-R")});
}

void DisplayControl::pickColor()
{
    QDBusInterface picker(QStringLiteral("org.kde.KWin"),
                          QStringLiteral("/ColorPicker"),
                          QStringLiteral("org.kde.kwin.ColorPicker"),
                          QDBusConnection::sessionBus());
    if (picker.isValid()) {
        picker.call(u"pick"_s);
    }
}
