#include "zapfastwatcher.h"

#include "zapfastbubble.h"

#include <QApplication>
#include <QSocketNotifier>
#include <QString>
#include <QTimer>
#include <dbus/dbus.h>

#include <QTextDocumentFragment>

namespace
{
QString readString(DBusMessageIter *it)
{
    const char *s = nullptr;
    if (dbus_message_iter_get_arg_type(it) == DBUS_TYPE_STRING)
        dbus_message_iter_get_basic(it, &s);
    dbus_message_iter_next(it);
    return QString::fromUtf8(s ? s : "");
}

QVariantMap readHints(DBusMessageIter *it)
{
    QVariantMap hints;
    if (dbus_message_iter_get_arg_type(it) != DBUS_TYPE_ARRAY)
        return hints;
    DBusMessageIter dict;
    dbus_message_iter_recurse(it, &dict);
    while (dbus_message_iter_get_arg_type(&dict) == DBUS_TYPE_DICT_ENTRY) {
        DBusMessageIter entry, variant;
        dbus_message_iter_recurse(&dict, &entry);
        const QString key = readString(&entry);
        dbus_message_iter_recurse(&entry, &variant);
        if (dbus_message_iter_get_arg_type(&variant) == DBUS_TYPE_STRING) {
            const char *v = nullptr;
            dbus_message_iter_get_basic(&variant, &v);
            hints.insert(key, QString::fromUtf8(v));
        } else if (dbus_message_iter_get_arg_type(&variant) == DBUS_TYPE_BYTE) {
            unsigned char v = 0;
            dbus_message_iter_get_basic(&variant, &v);
            hints.insert(key, int(v));
        }
        dbus_message_iter_next(&dict);
    }
    return hints;
}

QStringList readStringList(DBusMessageIter *it)
{
    QStringList list;
    if (dbus_message_iter_get_arg_type(it) == DBUS_TYPE_ARRAY) {
        DBusMessageIter items;
        dbus_message_iter_recurse(it, &items);
        while (dbus_message_iter_get_arg_type(&items) == DBUS_TYPE_STRING)
            list << readString(&items);
    }
    dbus_message_iter_next(it);
    return list;
}
}

ZapfastWatcher::ZapfastWatcher(QObject *parent)
    : QObject(parent)
{
}

ZapfastWatcher::~ZapfastWatcher()
{
    if (m_bubble) {
        delete m_bubble;
        m_bubble = nullptr;
    }
    if (m_notifier) {
        delete m_notifier;
        m_notifier = nullptr;
    }
    if (m_conn) {
        dbus_connection_close(m_conn);
        dbus_connection_unref(m_conn);
        m_conn = nullptr;
    }
}
bool ZapfastWatcher::isZapfast(const QString &appName, const QString &desktopEntry, const QString &origin)
{
    const QString a = appName.toLower();
    const QString d = desktopEntry.toLower();
    const QString o = origin.toLower();
    return a.contains(QStringLiteral("zapfast")) || d.contains(QStringLiteral("zapfast")) || o.contains(QStringLiteral("zapfast"));
}

QString ZapfastWatcher::bubbleText(const QString &title, const QString &body)
{
    const QString t = title.trimmed();
    const QString b = QTextDocumentFragment::fromHtml(body).toPlainText().simplified();
    if (t.isEmpty())
        return b;
    if (b.isEmpty())
        return t;
    return t + QStringLiteral(" — ") + b;
}

QVariantMap ZapfastWatcher::makeBubble(const QString &appName, const QString &title, const QString &body)
{
    const QString sender = title.trimmed().isEmpty() ? appName.trimmed() : title.trimmed();
    const QString text = body.trimmed().isEmpty() ? title.trimmed() : QTextDocumentFragment::fromHtml(body).toPlainText().simplified();
    return {{QStringLiteral("sender"), sender}, {QStringLiteral("text"), text}};
}

void ZapfastWatcher::setEnabled(bool on)
{
    if (on == m_enabled)
        return;
    if (on) {
        DBusError err;
        dbus_error_init(&err);
        m_conn = dbus_bus_get_private(DBUS_BUS_SESSION, &err);
        if (!m_conn) {
            qWarning("ZapfastWatcher: %s", err.message);
            dbus_error_free(&err);
            m_enabled = false;
            Q_EMIT enabledChanged();
            return;
        }
        dbus_connection_set_exit_on_disconnect(m_conn, false);

        DBusMessage *become = dbus_message_new_method_call("org.freedesktop.DBus", "/org/freedesktop/DBus", "org.freedesktop.DBus.Monitoring", "BecomeMonitor");
        const char *ruleList[] = {"type='method_call',interface='org.freedesktop.Notifications',member='Notify'"};
        const char **rules = ruleList;
        dbus_uint32_t flags = 0;
        dbus_message_append_args(become, DBUS_TYPE_ARRAY, DBUS_TYPE_STRING, &rules, 1, DBUS_TYPE_UINT32, &flags, DBUS_TYPE_INVALID);
        DBusMessage *reply = dbus_connection_send_with_reply_and_block(m_conn, become, 2000, &err);
        dbus_message_unref(become);
        if (!reply) {
            qWarning("ZapfastWatcher: %s", err.message);
            dbus_error_free(&err);
            dbus_connection_close(m_conn);
            dbus_connection_unref(m_conn);
            m_conn = nullptr;
            m_enabled = false;
            Q_EMIT enabledChanged();
            return;
        }
        dbus_message_unref(reply);

        dbus_connection_add_filter(
            m_conn,
            [](DBusConnection *, DBusMessage *message, void *self) {
                static_cast<ZapfastWatcher *>(self)->handle(message);
                return DBUS_HANDLER_RESULT_HANDLED;
            },
            this, nullptr);

        int fd = -1;
        dbus_connection_get_unix_fd(m_conn, &fd);
        m_notifier = new QSocketNotifier(fd, QSocketNotifier::Read, this);
        connect(m_notifier, &QSocketNotifier::activated, this, &ZapfastWatcher::dispatch);
        dispatch();
    } else {
        if (m_notifier) {
            m_notifier->deleteLater();
            m_notifier = nullptr;
        }
        if (m_conn) {
            dbus_connection_close(m_conn);
            dbus_connection_unref(m_conn);
            m_conn = nullptr;
        }
    }
    m_enabled = on;
    Q_EMIT enabledChanged();
}

void ZapfastWatcher::dispatch()
{
    if (!m_conn)
        return;
    if (!dbus_connection_read_write(m_conn, 0)) {
        if (m_notifier)
            m_notifier->setEnabled(false);
        return;
    }
    while (dbus_connection_dispatch(m_conn) == DBUS_DISPATCH_DATA_REMAINS) {
    }
}

void ZapfastWatcher::handle(DBusMessage *message)
{
    if (!dbus_message_is_method_call(message, "org.freedesktop.Notifications", "Notify"))
        return;
    DBusMessageIter it;
    if (!dbus_message_iter_init(message, &it))
        return;
    const QString appName = readString(&it);
    dbus_uint32_t replaces = 0;
    if (dbus_message_iter_get_arg_type(&it) == DBUS_TYPE_UINT32) {
        dbus_message_iter_get_basic(&it, &replaces);
        dbus_message_iter_next(&it);
    }
    const QString appIcon = readString(&it);
    const QString summary = readString(&it);
    const QString body = readString(&it);
    const QStringList actions = readStringList(&it);
    const QVariantMap hints = readHints(&it);

    const QString entry = hints.value(QStringLiteral("desktop-entry")).toString();
    const QString origin = hints.value(QStringLiteral("x-kde-origin-name")).toString();
    if (!isZapfast(appName, entry, origin))
        return;

    const QVariantMap b = makeBubble(appName, summary, body);
    const QString sender = b.value(QStringLiteral("sender")).toString();
    const QString text = b.value(QStringLiteral("text")).toString();

    Q_EMIT bubbleReceived(sender, text);
}

bool ZapfastWatcher::isZapfastNotification(const QVariantMap &notification) const
{
    return isZapfast(notification.value(QStringLiteral("app")).toString(),
                      notification.value(QStringLiteral("desktopEntry")).toString(),
                      notification.value(QStringLiteral("origin")).toString());
}

void ZapfastWatcher::showBubble(const QString &sender, const QString &text)
{
    if (!QApplication::instance())
        return;
    if (!m_bubble) {
        m_bubble = new ZapfastBubble(this);
        // A click on the cloud brings ZapFast forward.
        connect(m_bubble, &ZapfastBubble::activated, this, &ZapfastWatcher::bubbleActivated);
    }
    m_bubble->showMessage(sender, text);
}
