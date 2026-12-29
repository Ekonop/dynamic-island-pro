#include "devdashboard.h"

#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QSysInfo>
#include <QTime>
#include <QUrl>
#include <algorithm>
#include <sys/statvfs.h>

namespace {

QString relativeTime(qint64 epoch)
{
    if (epoch <= 0)
        return QString();
    const qint64 now = QDateTime::currentSecsSinceEpoch();
    const qint64 delta = qMax<qint64>(0, now - epoch);
    if (delta < 60)
        return QStringLiteral("just now");
    if (delta < 3600)
        return QStringLiteral("%1m ago").arg(delta / 60);
    if (delta < 86400)
        return QStringLiteral("%1h ago").arg(delta / 3600);
    if (delta < 7 * 86400)
        return QStringLiteral("%1d ago").arg(delta / 86400);
    const QDateTime dt = QDateTime::fromSecsSinceEpoch(epoch);
    return dt.date().year() == QDate::currentDate().year()
               ? dt.toString(QStringLiteral("d MMM"))
               : dt.toString(QStringLiteral("d MMM yyyy"));
}

QString humanBytes(double bytes)
{
    const double gb = bytes / (1024.0 * 1024.0 * 1024.0);
    if (gb >= 1.0)
        return QString::number(gb, 'f', 1) + QStringLiteral(" GB");
    return QString::number(bytes / (1024.0 * 1024.0), 'f', 0) + QStringLiteral(" MB");
}

QString formatUptime(qint64 seconds)
{
    const qint64 days = seconds / 86400;
    const qint64 hours = (seconds % 86400) / 3600;
    const qint64 minutes = (seconds % 3600) / 60;
    if (days > 0)
        return QStringLiteral("%1d %2h").arg(days).arg(hours);
    if (hours > 0)
        return QStringLiteral("%1h %2m").arg(hours).arg(minutes);
    return QStringLiteral("%1m").arg(minutes);
}

} // namespace

DevDashboard::DevDashboard(QObject *parent)
    : QObject(parent)
{
    m_scanTimer.setInterval(60000);
    connect(&m_scanTimer, &QTimer::timeout, this, [this]() {
        if (m_scanning)
            m_rescan = true;
        else
            startScan();
    });

    m_systemTimer.setInterval(2000);
    connect(&m_systemTimer, &QTimer::timeout, this, &DevDashboard::gatherSystem);

    connect(&m_git, qOverload<int, QProcess::ExitStatus>(&QProcess::finished),
            this, &DevDashboard::onGitFinished);
    connect(&m_git, &QProcess::errorOccurred, this, [this](QProcess::ProcessError error) {
        if (error == QProcess::FailedToStart)
            startNextJob();
    });

    m_kernelText = QSysInfo::kernelType() + QStringLiteral(" ") + QSysInfo::kernelVersion();
}

void DevDashboard::setEnabled(bool on)
{
    if (on == m_enabled)
        return;
    m_enabled = on;
    if (on) {
        m_scanTimer.start();
        m_systemTimer.start();
        startScan();
        gatherSystem();
    } else {
        m_scanTimer.stop();
        m_systemTimer.stop();
        m_jobs.clear();
        m_rescan = false;
        if (m_git.state() != QProcess::NotRunning)
            m_git.kill();
    }
    Q_EMIT enabledChanged();
}

void DevDashboard::refresh()
{
    if (!m_enabled)
        return;
    if (m_scanning)
        m_rescan = true;
    else
        startScan();
}

void DevDashboard::openRepo(const QString &path)
{
    if (!path.isEmpty())
        QDesktopServices::openUrl(QUrl::fromLocalFile(path));
}

int DevDashboard::dirtyCount() const
{
    int count = 0;
    for (auto it = m_repoByPath.cbegin(); it != m_repoByPath.cend(); ++it) {
        if (it.value().value(QStringLiteral("dirty")).toBool())
            ++count;
    }
    return count;
}

int DevDashboard::changedCount() const
{
    int count = 0;
    for (auto it = m_repoByPath.cbegin(); it != m_repoByPath.cend(); ++it)
        count += it.value().value(QStringLiteral("changedFiles")).toInt();
    return count;
}

void DevDashboard::startScan()
{
    if (!m_enabled)
        return;
    if (m_git.state() != QProcess::NotRunning) {
        m_rescan = true;
        return;
    }

    m_jobs.clear();
    m_repoByPath.clear();
    m_commitPool.clear();
    m_repos.clear();
    m_recentCommits.clear();
    Q_EMIT reposChanged();
    Q_EMIT recentCommitsChanged();
    Q_EMIT summaryChanged();

    QDir projectsDir(QDir::homePath() + QStringLiteral("/Projects"));
    const QStringList entries = projectsDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &name : entries) {
        const QString path = projectsDir.filePath(name);
        if (!QFileInfo::exists(path + QStringLiteral("/.git")))
            continue;
        m_jobs.enqueue(GitJob{name, path,
                              {QStringLiteral("status"), QStringLiteral("--porcelain=v2"),
                               QStringLiteral("--branch"), QStringLiteral("--show-stash")},
                              JobKind::Status});
        m_jobs.enqueue(GitJob{name, path,
                              {QStringLiteral("log"), QStringLiteral("-6"), QStringLiteral("--date=unix"),
                               QStringLiteral("--format=%H%x1f%an%x1f%ct%x1f%s")},
                              JobKind::Log});
    }

    if (!m_scanning) {
        m_scanning = true;
        Q_EMIT scanningChanged();
    }
    if (m_jobs.isEmpty()) {
        finishScan();
        return;
    }
    startNextJob();
}

void DevDashboard::startNextJob()
{
    if (m_jobs.isEmpty()) {
        finishScan();
        return;
    }
    m_currentJob = m_jobs.dequeue();
    QStringList args{QStringLiteral("-C"), m_currentJob.path};
    args += m_currentJob.args;
    m_git.start(QStringLiteral("git"), args);
}

void DevDashboard::onGitFinished(int exitCode, QProcess::ExitStatus exitStatus)
{
    if (exitStatus == QProcess::NormalExit && exitCode == 0) {
        const QString out = QString::fromUtf8(m_git.readAllStandardOutput());
        if (m_currentJob.kind == JobKind::Status)
            parseStatus(m_currentJob, out);
        else
            parseLog(m_currentJob, out);
    }
    startNextJob();
}

void DevDashboard::parseStatus(const GitJob &job, const QString &out)
{
    QVariantMap repo = m_repoByPath.value(job.path);
    repo[QStringLiteral("name")] = job.name;
    repo[QStringLiteral("path")] = job.path;
    repo[QStringLiteral("branch")] = QStringLiteral("detached");
    repo[QStringLiteral("upstream")] = QString();
    repo[QStringLiteral("ahead")] = 0;
    repo[QStringLiteral("behind")] = 0;
    repo[QStringLiteral("stash")] = 0;
    repo[QStringLiteral("changedFiles")] = 0;
    repo[QStringLiteral("untracked")] = 0;
    repo[QStringLiteral("dirty")] = false;

    int changed = 0;
    int untracked = 0;
    const QStringList lines = out.split(QLatin1Char('\n'));
    for (const QString &line : lines) {
        if (line.startsWith(QStringLiteral("# branch.head "))) {
            repo[QStringLiteral("branch")] = line.mid(14);
        } else if (line.startsWith(QStringLiteral("# branch.upstream "))) {
            repo[QStringLiteral("upstream")] = line.mid(18);
        } else if (line.startsWith(QStringLiteral("# branch.ab "))) {
            const QStringList parts = line.mid(12).split(QLatin1Char(' '), Qt::SkipEmptyParts);
            for (const QString &part : parts) {
                if (part.startsWith(QLatin1Char('+')))
                    repo[QStringLiteral("ahead")] = part.mid(1).toInt();
                else if (part.startsWith(QLatin1Char('-')))
                    repo[QStringLiteral("behind")] = part.mid(1).toInt();
            }
        } else if (line.startsWith(QStringLiteral("# stash "))) {
            repo[QStringLiteral("stash")] = line.mid(8).toInt();
        } else if (line.startsWith(QStringLiteral("1 ")) || line.startsWith(QStringLiteral("2 "))
                   || line.startsWith(QStringLiteral("u "))) {
            ++changed;
        } else if (line.startsWith(QStringLiteral("? "))) {
            ++untracked;
        }
    }

    repo[QStringLiteral("changedFiles")] = changed + untracked;
    repo[QStringLiteral("untracked")] = untracked;
    repo[QStringLiteral("dirty")] = changed + untracked > 0;
    m_repoByPath.insert(job.path, repo);
    publishRepos();
    Q_EMIT summaryChanged();
}

void DevDashboard::parseLog(const GitJob &job, const QString &out)
{
    QVariantMap repo = m_repoByPath.value(job.path);
    repo[QStringLiteral("name")] = job.name;
    repo[QStringLiteral("path")] = job.path;

    const QStringList lines = out.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    qint64 newest = 0;
    for (const QString &line : lines) {
        const QStringList parts = line.split(QChar(0x1f), Qt::KeepEmptyParts);
        if (parts.size() < 4)
            continue;
        const qint64 epoch = parts[2].toLongLong();
        QVariantMap commit;
        commit[QStringLiteral("repo")] = job.name;
        commit[QStringLiteral("hash")] = parts[0].left(7);
        commit[QStringLiteral("author")] = parts[1];
        commit[QStringLiteral("epoch")] = epoch;
        commit[QStringLiteral("message")] = parts[3];
        commit[QStringLiteral("time")] = relativeTime(epoch);
        m_commitPool.append(commit);

        if (epoch > newest) {
            newest = epoch;
            repo[QStringLiteral("lastCommit")] = parts[3];
            repo[QStringLiteral("lastEpoch")] = epoch;
            repo[QStringLiteral("lastTime")] = relativeTime(epoch);
            repo[QStringLiteral("author")] = parts[1];
            repo[QStringLiteral("lastHash")] = parts[0].left(7);
        }
    }
    if (!repo.contains(QStringLiteral("lastEpoch")))
        repo[QStringLiteral("lastEpoch")] = 0;
    m_repoByPath.insert(job.path, repo);
    publishRepos();
    publishCommits();
}

void DevDashboard::publishRepos()
{
    QVariantList list;
    list.reserve(m_repoByPath.size());
    for (auto it = m_repoByPath.cbegin(); it != m_repoByPath.cend(); ++it)
        list.append(it.value());
    std::sort(list.begin(), list.end(), [](const QVariant &a, const QVariant &b) {
        const QVariantMap am = a.toMap();
        const QVariantMap bm = b.toMap();
        const qint64 ae = am.value(QStringLiteral("lastEpoch")).toLongLong();
        const qint64 be = bm.value(QStringLiteral("lastEpoch")).toLongLong();
        if (ae != be)
            return ae > be;
        return am.value(QStringLiteral("name")).toString()
             < bm.value(QStringLiteral("name")).toString();
    });
    m_repos = list;
    Q_EMIT reposChanged();
}

void DevDashboard::publishCommits()
{
    QVariantList pool = m_commitPool;
    std::sort(pool.begin(), pool.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value(QStringLiteral("epoch")).toLongLong()
             > b.toMap().value(QStringLiteral("epoch")).toLongLong();
    });
    if (pool.size() > 40)
        pool = pool.mid(0, 40);
    for (QVariant &entry : pool) {
        QVariantMap map = entry.toMap();
        map[QStringLiteral("time")] = relativeTime(map.value(QStringLiteral("epoch")).toLongLong());
        entry = map;
    }
    m_recentCommits = pool;
    Q_EMIT recentCommitsChanged();
}

void DevDashboard::finishScan()
{
    if (m_scanning) {
        m_scanning = false;
        Q_EMIT scanningChanged();
    }
    m_lastScan = QLocale().toString(QTime::currentTime(), QStringLiteral("hh:mm:ss"));
    Q_EMIT lastScanChanged();
    if (m_rescan) {
        m_rescan = false;
        startScan();
    }
}

void DevDashboard::gatherSystem()
{
    // CPU: /proc/stat is cumulative; the delta between polls is the usage.
    QFile statFile(QStringLiteral("/proc/stat"));
    if (statFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QByteArray line = statFile.readLine();
        const QList<QByteArray> fields = line.simplified().split(' ');
        if (fields.size() >= 9) {
            quint64 values[8] = {0};
            for (int i = 0; i < 8; ++i)
                values[i] = fields[i + 1].toULongLong();
            const quint64 idle = values[3] + values[4];
            const quint64 total = values[0] + values[1] + values[2] + values[3]
                                + values[4] + values[5] + values[6] + values[7];
            if (m_lastCpuTotal > 0 && total > m_lastCpuTotal) {
                const double dTotal = total - m_lastCpuTotal;
                const double dIdle = idle - m_lastCpuIdle;
                m_cpuPercent = qBound(0.0, (1.0 - dIdle / dTotal) * 100.0, 100.0);
            }
            m_lastCpuTotal = total;
            m_lastCpuIdle = idle;
        }
    }

    // Memory
    QFile memFile(QStringLiteral("/proc/meminfo"));
    if (memFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        double totalKb = 0;
        double availableKb = 0;
        const QStringList lines = QString::fromUtf8(memFile.readAll()).split(QLatin1Char('\n'));
        for (const QString &line : lines) {
            if (line.startsWith(QStringLiteral("MemTotal:")))
                totalKb = line.mid(9).trimmed().split(QLatin1Char(' ')).value(0).toDouble();
            else if (line.startsWith(QStringLiteral("MemAvailable:")))
                availableKb = line.mid(13).trimmed().split(QLatin1Char(' ')).value(0).toDouble();
        }
        if (totalKb > 0) {
            const double usedKb = totalKb - availableKb;
            m_memPercent = qBound(0.0, usedKb / totalKb * 100.0, 100.0);
            m_memText = QStringLiteral("%1 / %2").arg(humanBytes(usedKb * 1024.0),
                                                     humanBytes(totalKb * 1024.0));
        }
    }

    // Disk
    struct statvfs vfs;
    if (statvfs("/", &vfs) == 0) {
        const double total = double(vfs.f_blocks) * vfs.f_frsize;
        const double free = double(vfs.f_bavail) * vfs.f_frsize;
        if (total > 0) {
            m_diskPercent = qBound(0.0, (total - free) / total * 100.0, 100.0);
            m_diskText = QStringLiteral("%1 / %2").arg(humanBytes(total - free), humanBytes(total));
        }
    }

    // Load average and uptime
    QFile loadFile(QStringLiteral("/proc/loadavg"));
    if (loadFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList parts = QString::fromUtf8(loadFile.readLine()).split(QLatin1Char(' '), Qt::SkipEmptyParts);
        if (parts.size() >= 3)
            m_loadText = QStringLiteral("%1  %2  %3").arg(parts[0], parts[1], parts[2]);
    }
    QFile upFile(QStringLiteral("/proc/uptime"));
    if (upFile.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const double seconds = QString::fromUtf8(upFile.readLine()).split(QLatin1Char(' ')).value(0).toDouble();
        m_uptimeText = formatUptime(qint64(seconds));
    }

    Q_EMIT systemChanged();
}
