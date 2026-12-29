#pragma once

#include <QHash>
#include <QObject>
#include <QProcess>
#include <QQueue>
#include <QString>
#include <QTimer>
#include <QVariantList>
#include <QVariantMap>
#include <qqmlintegration.h>

// Developer Dashboard: git health of ~/Projects plus live system metrics.
class DevDashboard : public QObject
{
    Q_OBJECT
    QML_ELEMENT

    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(bool scanning READ scanning NOTIFY scanningChanged)
    Q_PROPERTY(QString lastScan READ lastScan NOTIFY lastScanChanged)
    Q_PROPERTY(QVariantList repos READ repos NOTIFY reposChanged)
    Q_PROPERTY(QVariantList recentCommits READ recentCommits NOTIFY recentCommitsChanged)
    Q_PROPERTY(int repoCount READ repoCount NOTIFY summaryChanged)
    Q_PROPERTY(int dirtyCount READ dirtyCount NOTIFY summaryChanged)
    Q_PROPERTY(int changedCount READ changedCount NOTIFY summaryChanged)
    Q_PROPERTY(double cpuPercent READ cpuPercent NOTIFY systemChanged)
    Q_PROPERTY(double memPercent READ memPercent NOTIFY systemChanged)
    Q_PROPERTY(QString memText READ memText NOTIFY systemChanged)
    Q_PROPERTY(double diskPercent READ diskPercent NOTIFY systemChanged)
    Q_PROPERTY(QString diskText READ diskText NOTIFY systemChanged)
    Q_PROPERTY(QString loadText READ loadText NOTIFY systemChanged)
    Q_PROPERTY(QString uptimeText READ uptimeText NOTIFY systemChanged)
    Q_PROPERTY(QString kernelText READ kernelText NOTIFY systemChanged)

public:
    explicit DevDashboard(QObject *parent = nullptr);

    bool enabled() const { return m_enabled; }
    void setEnabled(bool on);
    bool scanning() const { return m_scanning; }
    QString lastScan() const { return m_lastScan; }
    QVariantList repos() const { return m_repos; }
    QVariantList recentCommits() const { return m_recentCommits; }
    int repoCount() const { return m_repoByPath.size(); }
    int dirtyCount() const;
    int changedCount() const;
    double cpuPercent() const { return m_cpuPercent; }
    double memPercent() const { return m_memPercent; }
    QString memText() const { return m_memText; }
    double diskPercent() const { return m_diskPercent; }
    QString diskText() const { return m_diskText; }
    QString loadText() const { return m_loadText; }
    QString uptimeText() const { return m_uptimeText; }
    QString kernelText() const { return m_kernelText; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void openRepo(const QString &path);

Q_SIGNALS:
    void enabledChanged();
    void scanningChanged();
    void lastScanChanged();
    void reposChanged();
    void recentCommitsChanged();
    void summaryChanged();
    void systemChanged();

private:
    enum class JobKind { Status, Log };
    struct GitJob {
        QString name;
        QString path;
        QStringList args;
        JobKind kind;
    };

    void startScan();
    void startNextJob();
    void onGitFinished(int exitCode, QProcess::ExitStatus status);
    void parseStatus(const GitJob &job, const QString &out);
    void parseLog(const GitJob &job, const QString &out);
    void finishScan();
    void publishRepos();
    void publishCommits();
    void gatherSystem();

    bool m_enabled{false};
    bool m_scanning{false};
    bool m_rescan{false};
    QString m_lastScan;

    QTimer m_scanTimer;
    QTimer m_systemTimer;
    QProcess m_git;
    QQueue<GitJob> m_jobs;
    GitJob m_currentJob;

    QHash<QString, QVariantMap> m_repoByPath;
    QVariantList m_repos;
    QVariantList m_commitPool;
    QVariantList m_recentCommits;

    quint64 m_lastCpuTotal{0};
    quint64 m_lastCpuIdle{0};
    double m_cpuPercent{0};
    double m_memPercent{0};
    QString m_memText;
    double m_diskPercent{0};
    QString m_diskText;
    QString m_loadText;
    QString m_uptimeText;
    QString m_kernelText;
};
