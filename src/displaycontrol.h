#pragma once

#include <QObject>
#include <QTimer>
#include <qqmlintegration.h>

/**
 * Linux & KDE Display Tools:
 * - Brightness control via KDE Solid PowerManagement
 * - Night Light (Blue light filter) & Temperature (KWin NightLight D-Bus)
 * - Spectacle Screen Capture triggers (Area, Window, Full, Recording)
 * - KWin Color Picker eyedropper
 */
class DisplayControl : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(int brightness READ brightness WRITE setBrightness NOTIFY brightnessChanged)
    Q_PROPERTY(bool nightLightAvailable READ nightLightAvailable NOTIFY nightLightChanged)
    Q_PROPERTY(bool nightLightRunning READ nightLightRunning NOTIFY nightLightChanged)
    Q_PROPERTY(int nightLightTemperature READ nightLightTemperature WRITE setNightLightTemperature NOTIFY nightLightChanged)
    Q_PROPERTY(QString lastPickedColor READ lastPickedColor NOTIFY colorPicked)

public:
    explicit DisplayControl(QObject *parent = nullptr);
    ~DisplayControl() override = default;

    int brightness() const { return m_brightness; }
    void setBrightness(int percent);

    bool nightLightAvailable() const { return m_nightLightAvailable; }
    bool nightLightRunning() const { return m_nightLightRunning; }
    int nightLightTemperature() const { return m_nightLightTemperature; }
    void setNightLightTemperature(int kelvin);

    QString lastPickedColor() const { return m_lastPickedColor; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void toggleNightLight();

    // Spectacle triggers
    Q_INVOKABLE void captureArea();
    Q_INVOKABLE void captureWindow();
    Q_INVOKABLE void captureFullscreen();
    Q_INVOKABLE void recordScreen();

    // Color picker
    Q_INVOKABLE void pickColor();

Q_SIGNALS:
    void brightnessChanged(int percent);
    void nightLightChanged();
    void colorPicked(const QString &hex);

private Q_SLOTS:
    void onKdeBrightnessChanged(int value);

private:
    void readBrightness();
    void readNightLight();

    int m_brightness = 100;
    int m_maxBrightness = 100;

    bool m_nightLightAvailable = false;
    bool m_nightLightRunning = false;
    int m_nightLightTemperature = 4500;
    uint m_inhibitCookie = 0;

    QString m_lastPickedColor = QStringLiteral("#ffffff");
    QTimer m_pollTimer;
};
