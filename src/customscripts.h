#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <qqmlintegration.h>

/**
 * Extensible Custom Script Tiles:
 * Discovers and runs user scripts from ~/.config/dynamic-island-pro/scripts/
 * and provides built-in system tiles (Kernel/Uptime, Packages, Dev).
 */
class CustomScripts : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantList tiles READ tiles NOTIFY tilesChanged)
    Q_PROPERTY(QString scriptsDir READ scriptsDir CONSTANT)

public:
    explicit CustomScripts(QObject *parent = nullptr);
    ~CustomScripts() override = default;

    QVariantList tiles() const { return m_tiles; }
    QString scriptsDir() const;

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void openScriptsFolder();
    Q_INVOKABLE void createSampleScript();
    Q_INVOKABLE bool createCustomScript(const QString &fileName, const QString &content);
    Q_INVOKABLE bool deleteCustomScript(const QString &fileName);
    Q_INVOKABLE void runTileAction(const QString &command);

Q_SIGNALS:
    void tilesChanged();

private:
    void runScripts();
    void updateBuiltInTiles();

    QTimer m_timer;
    QVariantList m_tiles;
};
