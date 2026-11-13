#include "applebridgewatcher.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTimer>

namespace
{
const QString kService = QStringLiteral("io.github.alnyz.AppleBridge");
const QString kPath = QStringLiteral("/AppleBridge");
const QString kInterface = QStringLiteral("io.github.alnyz.AppleBridge");
}

AppleBridgeWatcher::AppleBridgeWatcher(QObject *parent)
    : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    bus.connect(kService, kPath, kInterface, QStringLiteral("StatusChanged"), this, SLOT(onStatusChanged(QString)));
    bus.connect(kService, kPath, kInterface, QStringLiteral("AirPlayStateChanged"), this, SLOT(onAirplayStateChanged(bool)));
    bus.connect(kService, kPath, kInterface, QStringLiteral("AirPlayAudioStateChanged"), this, SLOT(onAirplayAudioStateChanged(bool)));
    bus.connect(kService, kPath, kInterface, QStringLiteral("ScreenMirroringStateChanged"), this, SLOT(onScreenMirroringStateChanged(bool)));

    // Initial fetch
    refresh();

    // Poll periodically in case the bridge service restarted
    auto *timer = new QTimer(this);
    timer->setInterval(4000);
    connect(timer, &QTimer::timeout, this, &AppleBridgeWatcher::refresh);
    timer->start();
}

void AppleBridgeWatcher::refresh()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("GetStatus"));
    auto *call = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(call, &QDBusPendingCallWatcher::finished, this, [this, call] {
        call->deleteLater();
        const QDBusPendingReply<QString> reply = *call;
        if (reply.isValid()) {
            parseStatus(reply.value());
        }
    });
}

void AppleBridgeWatcher::onStatusChanged(const QString &statusJson)
{
    parseStatus(statusJson);
}

void AppleBridgeWatcher::onAirplayStateChanged(bool active)
{
    if (m_airplayActive != active) {
        m_airplayActive = active;
        Q_EMIT airplayChanged(active);
    }
}

void AppleBridgeWatcher::onAirplayAudioStateChanged(bool active)
{
    if (m_airplayAudioActive != active) {
        m_airplayAudioActive = active;
        Q_EMIT airplayAudioChanged(active);
    }
}

void AppleBridgeWatcher::onScreenMirroringStateChanged(bool active)
{
    if (m_screenMirroringActive != active) {
        m_screenMirroringActive = active;
        Q_EMIT screenMirroringChanged(active);
    }
}

void AppleBridgeWatcher::parseStatus(const QString &statusJson)
{
    const auto doc = QJsonDocument::fromJson(statusJson.toUtf8());
    if (!doc.isObject())
        return;

    const auto obj = doc.object();
    const bool prevConnected = m_connected;
    const bool connected = obj.value(QStringLiteral("connected")).toBool();
    const QString name = obj.value(QStringLiteral("name")).toString(QStringLiteral("No iPhone connected"));
    const int battery = obj.value(QStringLiteral("battery")).toInt(-1);
    const bool charging = obj.value(QStringLiteral("charging")).toBool(false);
    const QString connType = obj.value(QStringLiteral("connection_type")).toString(QStringLiteral("none"));
    const bool airplay = obj.value(QStringLiteral("airplay_active")).toBool(false);
    const bool airplayAudio = obj.value(QStringLiteral("airplay_audio_active")).toBool(false);
    const bool screenMirroring = obj.value(QStringLiteral("screen_mirroring_active")).toBool(false);
    const QString iosVersion = obj.value(QStringLiteral("ios_version")).toString();

    bool changed = false;
    if (m_connected != connected || m_name != name || m_battery != battery ||
        m_charging != charging || m_connectionType != connType || m_iosVersion != iosVersion) {
        m_connected = connected;
        m_name = name;
        m_battery = battery;
        m_charging = charging;
        m_connectionType = connType;
        m_iosVersion = iosVersion;
        changed = true;
    }

    if (m_airplayActive != airplay) {
        m_airplayActive = airplay;
        Q_EMIT airplayChanged(airplay);
    }

    if (m_airplayAudioActive != airplayAudio) {
        m_airplayAudioActive = airplayAudio;
        Q_EMIT airplayAudioChanged(airplayAudio);
    }

    if (m_screenMirroringActive != screenMirroring) {
        m_screenMirroringActive = screenMirroring;
        Q_EMIT screenMirroringChanged(screenMirroring);
    }

    if (changed) {
        Q_EMIT statusChanged();
        if (!prevConnected && connected) {
            Q_EMIT deviceConnected(name, battery, charging);
        }
    }
}

void AppleBridgeWatcher::ringPhone()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("RingPhone"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::sendClipboard()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("SendClipboard"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::toggleAirPlay()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("ToggleAirPlay"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::toggleAirPlayAudio()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("ToggleAirPlayAudio"));
    auto *call = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(call, &QDBusPendingCallWatcher::finished, this, [this, call] {
        call->deleteLater();
        refresh();
    });
}

void AppleBridgeWatcher::toggleScreenMirroring()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("ToggleScreenMirroring"));
    auto *call = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(msg), this);
    connect(call, &QDBusPendingCallWatcher::finished, this, [this, call] {
        call->deleteLater();
        refresh();
    });
}

void AppleBridgeWatcher::openPhotos()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("OpenPhotos"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::openTether()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("OpenTether"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::openLocalSend()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("OpenLocalSend"));
    QDBusConnection::sessionBus().asyncCall(msg);
}

void AppleBridgeWatcher::showWindow()
{
    auto msg = QDBusMessage::createMethodCall(kService, kPath, kInterface, QStringLiteral("ShowWindow"));
    QDBusConnection::sessionBus().asyncCall(msg);
}
