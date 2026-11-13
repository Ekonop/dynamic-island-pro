#pragma once

#include <QObject>
#include <QVariantMap>
#include <qqmlintegration.h>

class AppleBridgeWatcher : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool connected READ isConnected NOTIFY statusChanged)
    Q_PROPERTY(QString name READ name NOTIFY statusChanged)
    Q_PROPERTY(int battery READ battery NOTIFY statusChanged)
    Q_PROPERTY(bool charging READ isCharging NOTIFY statusChanged)
    Q_PROPERTY(QString connectionType READ connectionType NOTIFY statusChanged)
    Q_PROPERTY(bool airplayActive READ isAirplayActive NOTIFY airplayChanged)
    Q_PROPERTY(bool airplayAudioActive READ isAirplayAudioActive NOTIFY airplayAudioChanged)
    Q_PROPERTY(bool screenMirroringActive READ isScreenMirroringActive NOTIFY screenMirroringChanged)
    Q_PROPERTY(QString iosVersion READ iosVersion NOTIFY statusChanged)

public:
    explicit AppleBridgeWatcher(QObject *parent = nullptr);

    bool isConnected() const { return m_connected; }
    QString name() const { return m_name; }
    int battery() const { return m_battery; }
    bool isCharging() const { return m_charging; }
    QString connectionType() const { return m_connectionType; }
    bool isAirplayActive() const { return m_airplayActive; }
    bool isAirplayAudioActive() const { return m_airplayAudioActive; }
    bool isScreenMirroringActive() const { return m_screenMirroringActive; }
    QString iosVersion() const { return m_iosVersion; }

    Q_INVOKABLE void ringPhone();
    Q_INVOKABLE void sendClipboard();
    Q_INVOKABLE void toggleAirPlay();
    Q_INVOKABLE void toggleAirPlayAudio();
    Q_INVOKABLE void toggleScreenMirroring();
    Q_INVOKABLE void openPhotos();
    Q_INVOKABLE void openTether();
    Q_INVOKABLE void openLocalSend();
    Q_INVOKABLE void showWindow();
    Q_INVOKABLE void refresh();

Q_SIGNALS:
    void statusChanged();
    void airplayChanged(bool active);
    void airplayAudioChanged(bool active);
    void screenMirroringChanged(bool active);
    void deviceConnected(const QString &name, int battery, bool charging);

private Q_SLOTS:
    void onStatusChanged(const QString &statusJson);
    void onAirplayStateChanged(bool active);
    void onAirplayAudioStateChanged(bool active);
    void onScreenMirroringStateChanged(bool active);

private:
    void parseStatus(const QString &statusJson);

    bool m_connected{false};
    QString m_name{QStringLiteral("No iPhone connected")};
    int m_battery{-1};
    bool m_charging{false};
    QString m_connectionType{QStringLiteral("none")};
    bool m_airplayActive{false};
    bool m_airplayAudioActive{false};
    bool m_screenMirroringActive{false};
    QString m_iosVersion;
};
