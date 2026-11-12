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

    // 1. Docker / Containers Status
    const QString s1 = dirPath + u"/10_docker_status.sh"_s;
    if (!QFile::exists(s1)) {
        createCustomScript(u"10_docker_status.sh"_s, QStringLiteral(
            "#!/usr/bin/env bash\n"
            "if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then\n"
            "  COUNT=$(docker ps -q 2>/dev/null | wc -l)\n"
            "  echo '{\"title\":\"Docker\",\"value\":\"'\"$COUNT\"' containers\",\"icon\":\"server-database\",\"color\":\"#2496ed\",\"action\":\"konsole -e docker ps\"}'\n"
            "else\n"
            "  echo '{\"title\":\"Docker Daemon\",\"value\":\"Idle / Stopped\",\"icon\":\"server-database\",\"color\":\"#64748b\"}'\n"
            "fi\n"
        ));
    }

    // 2. Local IP & Gateway
    const QString s2 = dirPath + u"/20_network_ip.sh"_s;
    if (!QFile::exists(s2)) {
        createCustomScript(u"20_network_ip.sh"_s, QStringLiteral(
            "#!/usr/bin/env bash\n"
            "IP=$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'src \\K\\S+')\n"
            "if [ -n \"$IP\" ]; then\n"
            "  echo '{\"title\":\"Local IP\",\"value\":\"'\"$IP\"'\",\"icon\":\"network-wireless\",\"color\":\"#10b981\",\"action\":\"wl-copy '\"$IP\"'\"}'\n"
            "else\n"
            "  echo '{\"title\":\"Network\",\"value\":\"Disconnected\",\"icon\":\"network-disconnect\",\"color\":\"#ef4444\"}'\n"
            "fi\n"
        ));
    }

    // 3. Root Disk Free Space
    const QString s3 = dirPath + u"/30_disk_space.sh"_s;
    if (!QFile::exists(s3)) {
        createCustomScript(u"30_disk_space.sh"_s, QStringLiteral(
            "#!/usr/bin/env bash\n"
            "SPACE=$(df -h / 2>/dev/null | awk 'NR==2 {print $4 \" free (\" $5 \" used)\"}')\n"
            "echo '{\"title\":\"Root Storage\",\"value\":\"'\"$SPACE\"'\",\"icon\":\"drive-harddisk\",\"color\":\"#f59e0b\",\"action\":\"dolphin /\"}'\n"
        ));
    }

    // 4. PipeWire Audio Server Status
    const QString s4 = dirPath + u"/40_pipewire_status.sh"_s;
    if (!QFile::exists(s4)) {
        createCustomScript(u"40_pipewire_status.sh"_s, QStringLiteral(
            "#!/usr/bin/env bash\n"
            "if systemctl --user is-active --quiet pipewire; then\n"
            "  echo '{\"title\":\"PipeWire\",\"value\":\"Active & Synced\",\"icon\":\"audio-speakers\",\"color\":\"#8b5cf6\",\"action\":\"pavucontrol\"}'\n"
            "else\n"
            "  echo '{\"title\":\"PipeWire\",\"value\":\"Inactive\",\"icon\":\"audio-volume-muted\",\"color\":\"#ef4444\"}'\n"
            "fi\n"
        ));
    }

    // 5. Git Status in Active Workspace
    const QString s5 = dirPath + u"/50_git_workspace.sh"_s;
    if (!QFile::exists(s5)) {
        createCustomScript(u"50_git_workspace.sh"_s, QStringLiteral(
            "#!/usr/bin/env bash\n"
            "DIR=\"$HOME/Projects/dynamic-island-pro\"\n"
            "if [ -d \"$DIR/.git\" ]; then\n"
            "  BRANCH=$(git -C \"$DIR\" branch --show-current 2>/dev/null || echo \"main\")\n"
            "  DIFFS=$(git -C \"$DIR\" status --porcelain 2>/dev/null | wc -l)\n"
            "  echo '{\"title\":\"Git [pro]\",\"value\":\"'\"$BRANCH\"' ('\"$DIFFS\"' mod)\",\"icon\":\"vcs-branch\",\"color\":\"#ec4899\"}'\n"
            "else\n"
            "  echo '{\"title\":\"Git Status\",\"value\":\"Ready\",\"icon\":\"vcs-branch\",\"color\":\"#64748b\"}'\n"
            "fi\n"
        ));
    }
}

bool CustomScripts::createCustomScript(const QString &fileName, const QString &content)
{
    const QString dirPath = scriptsDir();
    QDir().mkpath(dirPath);

    QFile file(dirPath + u"/"_s + fileName);
    if (!file.open(QIODevice::WriteOnly | QIODevice::Text)) {
        return false;
    }
    file.write(content.toUtf8());
    file.close();
    file.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ExeOwner |
                        QFileDevice::ReadGroup | QFileDevice::ExeGroup);
    refresh();
    return true;
}

bool CustomScripts::deleteCustomScript(const QString &fileName)
{
    const QString filePath = scriptsDir() + u"/"_s + fileName;
    bool ok = QFile::remove(filePath);
    if (ok) {
        refresh();
    }
    return ok;
}

void CustomScripts::runTileAction(const QString &command)
{
    if (command.trimmed().isEmpty()) return;
    QProcess::startDetached(QStringLiteral("bash"), {QStringLiteral("-c"), command});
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
                tile[u"file"_s] = file;
                tile[u"title"_s] = obj.value(u"title"_s).toString(file);
                tile[u"value"_s] = obj.value(u"value"_s).toString();
                tile[u"icon"_s] = obj.value(u"icon"_s).toString(u"application-x-executable"_s);
                tile[u"color"_s] = obj.value(u"color"_s).toString(u"#a855f7"_s);
                tile[u"action"_s] = obj.value(u"action"_s).toString();
                m_tiles.append(tile);
            } else if (!out.isEmpty()) {
                QVariantMap tile;
                tile[u"file"_s] = file;
                tile[u"title"_s] = file;
                tile[u"value"_s] = QString::fromUtf8(out);
                tile[u"icon"_s] = u"application-x-executable"_s;
                tile[u"color"_s] = u"#22c55e"_s;
                m_tiles.append(tile);
            }
        }
    }
}
