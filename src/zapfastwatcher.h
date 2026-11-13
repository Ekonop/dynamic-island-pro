#pragma once

#include <QObject>
#include <QString>
#include <QVariantMap>
#include <qqmlintegration.h>

class QSocketNotifier;
class ZapfastBubble;
struct DBusConnection;
struct DBusMessage;

// Watches ZapFast's incoming-message notifications and pops them out of the island as a cloud.
class ZapfastWatcher : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit ZapfastWatcher(QObject *parent = nullptr);
    ~ZapfastWatcher() override;

    bool enabled() const { return m_enabled; }
    void setEnabled(bool on);

    // Detection helpers (testable).
    static bool isZapfast(const QString &appName, const QString &desktopEntry, const QString &origin);
    // Combines a notification title/body into bubble text.
    static QString bubbleText(const QString &title, const QString &body);
    // Builds a bubble payload map {sender, text} from a notification's parts.
    static QVariantMap makeBubble(const QString &appName, const QString &title, const QString &body);

    // Show the floating cloud (used when the user prefers bubbles over island alerts).
    Q_INVOKABLE void showBubble(const QString &sender, const QString &text);

    // True when a notification map came from ZapFast, so the island can leave it to the cloud.
    Q_INVOKABLE bool isZapfastNotification(const QVariantMap &notification) const;

Q_SIGNALS:
    void enabledChanged();
    void bubbleReceived(const QString &sender, const QString &text);
    // The cloud was clicked; the app behind it should come forward.
    void bubbleActivated();

private:
    friend class TestZapfast;
    void handle(DBusMessage *message);
    void dispatch();

    DBusConnection *m_conn = nullptr;
    QSocketNotifier *m_notifier = nullptr;
    bool m_enabled = false;
    ZapfastBubble *m_bubble = nullptr;
};
