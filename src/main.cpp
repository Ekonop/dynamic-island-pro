#include <LayerShellQt/Window>
#include <QApplication>
#include <QDBusConnection>
#include <QDBusInterface>
#include <QQmlApplicationEngine>
#include <QQuickWindow>

#include "islanddbusbridge.h"
#include "zapfastwatcher.h"

int main(int argc, char *argv[])
{
    // QApplication, not QGuiApplication: the settings window uses the desktop style, which needs QtWidgets.
    QApplication app(argc, argv);
    app.setDesktopFileName(QStringLiteral("dynamic-island-pro"));
    app.setApplicationDisplayName(QStringLiteral("Dynamic Island Pro"));

    const QString serviceName = QStringLiteral("io.github.alnyz.DynamicIslandPro");
    const QString objectPath = QStringLiteral("/Island");
    const QString interfaceName = QStringLiteral("io.github.alnyz.DynamicIslandPro");

    const QStringList args = app.arguments();
    const bool wantsSettings = args.contains(QStringLiteral("--settings")) || args.contains(QStringLiteral("-s"));
    const bool wantsToggle = args.contains(QStringLiteral("--toggle")) || args.contains(QStringLiteral("-t"));

    auto bus = QDBusConnection::sessionBus();
    if (!bus.registerService(serviceName)) {
        // Another instance is already running! Trigger action on existing instance and exit cleanly.
        QDBusInterface remote(serviceName, objectPath, interfaceName, bus);
        if (remote.isValid()) {
            if (wantsSettings) {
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

    QQmlApplicationEngine engine;
    engine.loadFromModule("Island", "Main");
    if (engine.rootObjects().isEmpty())
        return 1;

    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    auto *layer = LayerShellQt::Window::get(window);
    // KWin maps unknown scopes to a normal window, which Show Desktop hides.
    layer->setScope(QStringLiteral("dock"));
    layer->setLayer(LayerShellQt::Window::LayerOverlay);
    layer->setAnchors(LayerShellQt::Window::AnchorTop);
    // -1 ignores other docks' reserved space, so a top panel doesn't push the island below it.
    layer->setExclusiveZone(-1);
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
    layer->setMargins({0, 0, 0, 0});
    window->show();

    // Register D-Bus bridge for single-instance control
    auto *bridge = new IslandDBusBridge(window, &app);
    bus.registerObject(objectPath, bridge, QDBusConnection::ExportAllSlots);

    // Watch ZapFast incoming messages and pop them out as a bubble.
    auto *zapfast = new ZapfastWatcher(&app);
    zapfast->setEnabled(true);

    if (wantsSettings) {
        bridge->showSettings();
    } else if (wantsToggle || args.contains(QStringLiteral("--open")) || args.contains(QStringLiteral("-o"))) {
        bridge->open();
    }

    return app.exec();
}
