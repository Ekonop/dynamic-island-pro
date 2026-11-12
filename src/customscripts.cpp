#include "customscripts.h"

#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
#include <QStandardPaths>
#include <QUrl>

using namespace Qt::StringLiterals;

CustomScripts::CustomScripts(QObject *parent)
    : QObject(parent)
{
    createSampleScript();

    connect(&m_timer, &QTimer::timeout, this, &CustomScripts::refresh);
    m_timer.start(4000);

    refresh();
}

QString CustomScripts::scriptsDir() const
{
    return QStandardPaths::writableLocation(QStandardPaths::ConfigLocation) + u"/dynamic-island-pro/scripts"_s;
}

void CustomScripts::createSampleScript()
{
    const QString dirPath = scriptsDir();
    QDir().mkpath(dirPath);

    const QString sample = dirPath + u"/docker_status.sh"_s;
    if (!QFile::exists(sample)) {
        QFile file(sample);
        if (file.open(QIODevice::WriteOnly | QIODevice::Text)) {
            file.write(
                "#!/usr/bin/env bash\n"
                "# Sample tile script for Dynamic Island Pro\n"
                "if command -v docker >/dev/null 2>&1; then\n"
                "  COUNT=$(docker ps -q 2>/dev/null | wc -l)\n"
                "  echo '{\"title\":\"Docker\",\"value\":\"'\"$COUNT\"' running\",\"icon\":\"server-database\",\"color\":\"#2496ed\"}'\n"
                "else\n"
                "  echo '{\"title\":\"Containers\",\"value\":\"Ready\",\"icon\":\"server-database\",\"color\":\"#888888\"}'\n"
                "fi\n"
            );
            file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner |
                                QFileDevice::ReadGroup | QFileDevice::ExeGroup);
        }
    }
}

void CustomScripts::openScriptsFolder()
{
    QDesktopServices::openUrl(QUrl::fromLocalFile(scriptsDir()));
}

void CustomScripts::refresh()
{
    m_tiles.clear();
    updateBuiltInTiles();
    runScripts();
    Q_EMIT tilesChanged();
}

void CustomScripts::updateBuiltInTiles()
{
    // 1. Linux Kernel & Uptime
    QFile uptimeFile(QStringLiteral("/proc/uptime"));
    if (uptimeFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        double uptimeSec = uptimeFile.readAll().split(' ').first().toDouble();
        int hours = static_cast<int>(uptimeSec) / 3600;
        int mins = (static_cast<int>(uptimeSec) % 3600) / 60;

        QFile versionFile(QStringLiteral("/proc/sys/kernel/osrelease"));
        QString release = u"Linux"_s;
        if (versionFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
            release = versionFile.readAll().trimmed();
        }

        QVariantMap tile;
        tile[u"title"_s] = release;
        tile[u"value"_s] = QStringLiteral("Uptime: %1h %2m").arg(hours).arg(mins);
        tile[u"icon"_s] = u"distributor-logo"_s;
        tile[u"color"_s] = u"#38bdf8"_s;
        m_tiles.append(tile);
    }

    // 2. KDE Plasma Version
    QProcess kwinProc;
    kwinProc.start(QStringLiteral("kwin_wayland"), {QStringLiteral("--version")});
    if (kwinProc.waitForFinished(500)) {
        QString kwinVer = QString::fromUtf8(kwinProc.readAllStandardOutput()).trimmed();
        if (!kwinVer.isEmpty()) {
            QVariantMap tile;
            tile[u"title"_s] = u"KDE Plasma & Wayland"_s;
            tile[u"value"_s] = kwinVer.split(u'\n').first();
            tile[u"icon"_s] = u"kde"_s;
            tile[u"color"_s] = u"#1d99f3"_s;
            m_tiles.append(tile);
        }
    }
}

void CustomScripts::runScripts()
{
    QDir dir(scriptsDir());
    const QStringList files = dir.entryList(QDir::Files | QDir::Executable, QDir::Name);

    for (const QString &file : files) {
        QProcess proc;
        proc.start(dir.filePath(file), {});
        if (proc.waitForFinished(800) && proc.exitCode() == 0) {
            QByteArray out = proc.readAllStandardOutput().trimmed();
            QJsonDocument doc = QJsonDocument::fromJson(out);
            if (doc.isObject()) {
                QJsonObject obj = doc.object();
                QVariantMap tile;
                tile[u"title"_s] = obj.value(u"title"_s).toString(file);
                tile[u"value"_s] = obj.value(u"value"_s).toString();
                tile[u"icon"_s] = obj.value(u"icon"_s).toString(u"application-x-executable"_s);
                tile[u"color"_s] = obj.value(u"color"_s).toString(u"#a855f7"_s);
                m_tiles.append(tile);
            } else if (!out.isEmpty()) {
                QVariantMap tile;
                tile[u"title"_s] = file;
                tile[u"value"_s] = QString::fromUtf8(out);
                tile[u"icon"_s] = u"application-x-executable"_s;
                tile[u"color"_s] = u"#22c55e"_s;
                m_tiles.append(tile);
            }
        }
    }
}
