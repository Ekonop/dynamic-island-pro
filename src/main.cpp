#include <LayerShellQt/Window>
#include <QApplication>
#include <QCoreApplication>
#include <QDBusConnectionInterface>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QTextStream>
#include <QQmlApplicationEngine>
#include <QQuickWindow>

#include "islanddbusbridge.h"
#include "sshdwatcher.h"

int main(int argc, char *argv[])
{
    const QString serviceName = QStringLiteral("io.github.alnyz.DynamicIslandPro");
    const QString objectPath = QStringLiteral("/Island");
    const QString interfaceName = QStringLiteral("io.github.alnyz.DynamicIslandPro");

    // Remote-control flags talk to the running island over D-Bus and need no
    // display, so they also work over SSH (an agent asking --ssh-status, or
    // opening the dashboard). Only when no island is running do we fall
    // through and start one.
    {
        QStringList rawArgs;
        for (int i = 1; i < argc; ++i)
            rawArgs.append(QString::fromLocal8Bit(argv[i]));
        const bool remoteFlag = rawArgs.contains(QStringLiteral("--ssh-status"))
            || rawArgs.contains(QStringLiteral("--dev-dashboard"))
            || rawArgs.contains(QStringLiteral("--ssh-sessions"))
            || rawArgs.contains(QStringLiteral("--settings"))
            || rawArgs.contains(QStringLiteral("-s"))
            || rawArgs.contains(QStringLiteral("--toggle"))
            || rawArgs.contains(QStringLiteral("-t"))
            || rawArgs.contains(QStringLiteral("--open"))
            || rawArgs.contains(QStringLiteral("-o"));
        if (remoteFlag) {
            QCoreApplication coreApp(argc, argv);
            auto bus = QDBusConnection::sessionBus();
            const bool running = bus.isConnected() && bus.interface()
                && bus.interface()->isServiceRegistered(serviceName).value();
            if (running) {
                QDBusInterface remote(serviceName, objectPath, interfaceName, bus);
                if (rawArgs.contains(QStringLiteral("--ssh-status"))) {
                    const QDBusReply<QString> reply = remote.call(QStringLiteral("sshStatus"));
                    if (reply.isValid())
                        QTextStream(stdout) << reply.value() << '\n';
                    else
                        QTextStream(stderr) << "sshStatus failed: " << reply.error().message() << '\n';
                    return reply.isValid() ? 0 : 1;
                }
                if (rawArgs.contains(QStringLiteral("--ssh-sessions")))
                    remote.call(QStringLiteral("openSshSessions"));
                else if (rawArgs.contains(QStringLiteral("--dev-dashboard")))
                    remote.call(QStringLiteral("openDevDashboard"));
                else if (rawArgs.contains(QStringLiteral("--settings")) || rawArgs.contains(QStringLiteral("-s")))
                    remote.call(QStringLiteral("showSettings"));
                else if (rawArgs.contains(QStringLiteral("--toggle")) || rawArgs.contains(QStringLiteral("-t")))
                    remote.call(QStringLiteral("toggle"));
                else
                    remote.call(QStringLiteral("open"));
                return 0;
            }
            if (rawArgs.contains(QStringLiteral("--ssh-status"))) {
                QTextStream(stderr) << "Dynamic Island Pro is not running; no SSH status to report.\n";
                return 1;
            }
        }
    }

    // QApplication, not QGuiApplication: the settings window uses the desktop style, which needs QtWidgets.
    QApplication app(argc, argv);
    app.setDesktopFileName(QStringLiteral("dynamic-island-pro"));
    app.setApplicationDisplayName(QStringLiteral("Dynamic Island Pro"));

    const QStringList args = app.arguments();
    const bool wantsSettings = args.contains(QStringLiteral("--settings")) || args.contains(QStringLiteral("-s"));
    const bool wantsToggle = args.contains(QStringLiteral("--toggle")) || args.contains(QStringLiteral("-t"));
    const bool wantsDevDashboard = args.contains(QStringLiteral("--dev-dashboard"));
    const bool wantsSshSessions = args.contains(QStringLiteral("--ssh-sessions"));
    const bool wantsSshStatus = args.contains(QStringLiteral("--ssh-status"));

    auto bus = QDBusConnection::sessionBus();
    if (!bus.registerService(serviceName)) {
        // Another instance is already running! Trigger action on existing instance and exit cleanly.
        QDBusInterface remote(serviceName, objectPath, interfaceName, bus);
        if (remote.isValid()) {
            if (wantsSshStatus) {
                const QDBusReply<QString> reply = remote.call(QStringLiteral("sshStatus"));
                if (reply.isValid())
                    QTextStream(stdout) << reply.value() << '\n';
                else
                    QTextStream(stderr) << "sshStatus failed: " << reply.error().message() << '\n';
                return reply.isValid() ? 0 : 1;
            } else if (wantsSshSessions) {
                remote.call(QStringLiteral("openSshSessions"));
            } else if (wantsDevDashboard) {
                remote.call(QStringLiteral("openDevDashboard"));
            } else if (wantsSettings) {
                remote.call(QStringLiteral("showSettings"));
            } else if (wantsToggle) {
                remote.call(QStringLiteral("toggle"));
            } else {
                remote.call(QStringLiteral("open"));
            }
        }
        return 0;
    }

    // Closing the settings window must not quit the island.
    app.setQuitOnLastWindowClosed(false);

    // The tray icon belongs to the independent sshd-monitor tool; the island
    // watcher only feeds the SSH Sessions section.
    SshdWatcher::setMode(SshdWatcher::Mode::EmbeddedNoTray);

    QQmlApplicationEngine engine;
    engine.loadFromModule("Island", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    auto *layer = LayerShellQt::Window::get(window);
    // KWin maps unknown scopes to a normal window, which Show Desktop hides.
    // "notification" is a known scope that KWin stacks above docks, so a
    // plasmashell refresh recreating its panel surface cannot cover the island.
    layer->setScope(QStringLiteral("notification"));
    layer->setLayer(LayerShellQt::Window::LayerOverlay);
    layer->setAnchors(LayerShellQt::Window::AnchorTop);
    // -1 ignores other docks' reserved space, so a top panel doesn't push the island below it.
    layer->setExclusiveZone(-1);
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
    layer->setMargins({0, 0, 0, 0});
    window->show();

    // Register D-Bus bridge for single-instance control
    auto *bridge = new IslandDBusBridge(window, &app);
    bus.registerObject(objectPath, bridge,
                       QDBusConnection::ExportAllSlots
                           | QDBusConnection::ExportAllProperties
                           | QDBusConnection::ExportAllSignals);

    if (wantsSshSessions) {
        bridge->openSshSessions();
    } else if (wantsDevDashboard) {
        bridge->openDevDashboard();
    } else if (wantsSettings) {
        bridge->showSettings();
    } else if (wantsToggle || args.contains(QStringLiteral("--open")) || args.contains(QStringLiteral("-o"))) {
        bridge->open();
    }

    return app.exec();
}
