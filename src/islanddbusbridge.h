#pragma once

#include <QMetaObject>
#include <QObject>

class IslandDBusBridge : public QObject
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "io.github.alnyz.DynamicIslandPro")

public:
    explicit IslandDBusBridge(QObject *root, QObject *parent = nullptr)
        : QObject(parent), m_root(root) {}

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

private:
    QObject *m_root = nullptr;
};
