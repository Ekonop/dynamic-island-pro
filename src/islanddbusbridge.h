#pragma once

#include <QMetaMethod>
#include <QMetaObject>
#include <QMetaProperty>
#include <QObject>
#include <QString>

#include "sshdwatcher.h"

class IslandDBusBridge : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "io.github.alnyz.DynamicIslandPro")
    // Whether the island's panel is open. Other programs (the notch cloud) watch this
    // so they can stay out of the way while the panel is up.
    Q_PROPERTY(bool panelOpen READ panelOpen NOTIFY panelOpenChanged)

public:
    explicit IslandDBusBridge(QObject *root, QObject *parent = nullptr)
        : QObject(parent), m_root(root)
    {
        // The root window's panelOpen property carries a notify signal; re-emit it so
        // D-Bus clients see the change.
        if (m_root) {
            const auto meta = m_root->metaObject();
            const int idx = meta->indexOfProperty("panelOpen");
            if (idx >= 0) {
                const QMetaProperty property = meta->property(idx);
                if (property.hasNotifySignal()) {
                    const QMetaMethod src = property.notifySignal();
                    const QMetaMethod dst = this->metaObject()->method(
                        this->metaObject()->indexOfSignal("panelOpenChanged()"));
                    QObject::connect(m_root, src, this, dst);
                }
            }
        }
    }

    bool panelOpen() const
    {
        return m_root && m_root->property("panelOpen").toBool();
    }

public Q_SLOTS:
    void open() {
        if (m_root) QMetaObject::invokeMethod(m_root, "openIsland");
    }
    void toggle() {
        if (m_root) QMetaObject::invokeMethod(m_root, "toggleIsland");
    }
    void showSettings() {
        if (m_root) QMetaObject::invokeMethod(m_root, "showSettings");
    }
    void openDevDashboard() {
        if (m_root) QMetaObject::invokeMethod(m_root, "openDevDashboard");
    }
    void openSshSessions() {
        if (m_root) QMetaObject::invokeMethod(m_root, "openSshSessions");
    }
    // Live SSH sessions as JSON, for scripts and other agents.
    QString sshStatus() {
        auto *watcher = SshdWatcher::instance();
        return watcher ? watcher->statusJson() : QStringLiteral("{}");
    }
    void postSecurityAlert(const QString &threatType, const QString &title, const QString &details, const QString &severity, const QString &mac) {
        if (m_root) {
            QMetaObject::invokeMethod(m_root, "showSecurityAlert",
                Q_ARG(QVariant, threatType),
                Q_ARG(QVariant, title),
                Q_ARG(QVariant, details),
                Q_ARG(QVariant, severity),
                Q_ARG(QVariant, mac));
        }
    }
    void postDeviceAlert(const QString &mac, const QString &name, const QString &vendor, const QString &ip, bool connected) {
        if (m_root) {
            QMetaObject::invokeMethod(m_root, "showDeviceAlert",
                Q_ARG(QVariant, mac),
                Q_ARG(QVariant, name),
                Q_ARG(QVariant, vendor),
                Q_ARG(QVariant, ip),
                Q_ARG(QVariant, connected));
        }
    }
    void postPrivacyAlert(bool enabled, const QString &mode) {
        if (m_root) {
            QMetaObject::invokeMethod(m_root, "showPrivacyAlert",
                Q_ARG(QVariant, enabled),
                Q_ARG(QVariant, mode));
        }
    }

Q_SIGNALS:
    void panelOpenChanged();

private:
    QObject *m_root = nullptr;
};
