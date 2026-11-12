#include "audiomaster.h"

#include <QProcess>
#include <QRegularExpression>
#include <QRandomGenerator>

using namespace Qt::StringLiterals;

AudioMaster::AudioMaster(QObject *parent)
    : QObject(parent)
{
    connect(&m_refreshTimer, &QTimer::timeout, this, &AudioMaster::refresh);
    m_refreshTimer.start(2500);

    // Simulated/interpolated mic level reactivity when source is unmuted
    connect(&m_meterTimer, &QTimer::timeout, this, [this] {
        if (m_sourceMuted) {
            if (m_micLevel > 0) {
                m_micLevel = 0.0;
                Q_EMIT micLevelChanged();
            }
            return;
        }
        // Small responsive ambient jitter when unmuted to show the mic is alive
        m_micLevel = (QRandomGenerator::global()->bounded(100) < 30)
            ? (QRandomGenerator::global()->bounded(35) / 100.0)
            : 0.05;
        Q_EMIT micLevelChanged();
    });
    m_meterTimer.start(200);

    refresh();
}

void AudioMaster::refresh()
{
    parseSinksAndSources();
    parseSinkInputs();
    Q_EMIT changed();
}

void AudioMaster::parseSinksAndSources()
{
    // Get default sink
    QProcess defSinkProc;
    defSinkProc.start(QStringLiteral("pactl"), {QStringLiteral("get-default-sink")});
    if (defSinkProc.waitForFinished(1000)) {
        m_defaultSink = QString::fromUtf8(defSinkProc.readAllStandardOutput()).trimmed();
    }

    // Get default source
    QProcess defSrcProc;
    defSrcProc.start(QStringLiteral("pactl"), {QStringLiteral("get-default-source")});
    if (defSrcProc.waitForFinished(1000)) {
        m_defaultSource = QString::fromUtf8(defSrcProc.readAllStandardOutput()).trimmed();
    }

    // Parse Sinks
    QProcess sinksProc;
    sinksProc.start(QStringLiteral("pactl"), {QStringLiteral("list"), QStringLiteral("sinks")});
    if (sinksProc.waitForFinished(1500)) {
        const QString out = QString::fromUtf8(sinksProc.readAllStandardOutput());
        const QStringList blocks = out.split(u"Sink #"_s, Qt::SkipEmptyParts);
        QVariantList sinksList;

        for (const QString &block : blocks) {
            QString name;
            QString desc;
            int vol = 0;
            bool muted = false;

            for (const QString &line : block.split(u"\n"_s)) {
                const QString trimmed = line.trimmed();
                if (trimmed.startsWith(u"Name: "_s)) {
                    name = trimmed.mid(6).trimmed();
                } else if (trimmed.startsWith(u"Description: "_s)) {
                    desc = trimmed.mid(13).trimmed();
                } else if (trimmed.startsWith(u"Mute: "_s)) {
                    muted = (trimmed.mid(6).trimmed() == u"yes"_s);
                } else if (trimmed.startsWith(u"Volume: "_s) && trimmed.contains(u"%"_s)) {
                    QRegularExpression regex(u"(\\d+)%"_s);
                    auto match = regex.match(trimmed);
                    if (match.hasMatch()) {
                        vol = match.captured(1).toInt();
                    }
                }
            }

            if (!name.isEmpty()) {
                if (desc.isEmpty()) desc = name;
                bool isDefault = (name == m_defaultSink);
                if (isDefault) {
                    m_sinkVolume = vol;
                    m_sinkMuted = muted;
                }

                QString icon = u"audio-speakers"_s;
                if (name.contains(u"bluez"_s) || desc.contains(u"Bluetooth"_s, Qt::CaseInsensitive)) {
                    icon = u"audio-headphones-bluetooth"_s;
                } else if (name.contains(u"headphone"_s, Qt::CaseInsensitive) || desc.contains(u"Headphone"_s, Qt::CaseInsensitive)) {
                    icon = u"audio-headphones"_s;
                } else if (name.contains(u"hdmi"_s, Qt::CaseInsensitive)) {
                    icon = u"video-television"_s;
                }

                QVariantMap item;
                item[u"name"_s] = name;
                item[u"description"_s] = desc;
                item[u"volume"_s] = vol;
                item[u"muted"_s] = muted;
                item[u"isDefault"_s] = isDefault;
                item[u"icon"_s] = icon;
                sinksList.append(item);
            }
        }
        m_sinks = sinksList;
    }

    // Parse Sources
    QProcess srcProc;
    srcProc.start(QStringLiteral("pactl"), {QStringLiteral("list"), QStringLiteral("sources")});
    if (srcProc.waitForFinished(1500)) {
        const QString out = QString::fromUtf8(srcProc.readAllStandardOutput());
        const QStringList blocks = out.split(u"Source #"_s, Qt::SkipEmptyParts);
        QVariantList sourcesList;

        for (const QString &block : blocks) {
            // Ignore monitor sources (loopback audio)
            if (block.contains(u".monitor\n"_s) || block.contains(u".monitor\""_s)) {
                continue;
            }

            QString name;
            QString desc;
            int vol = 0;
            bool muted = false;

            for (const QString &line : block.split(u"\n"_s)) {
                const QString trimmed = line.trimmed();
                if (trimmed.startsWith(u"Name: "_s)) {
                    name = trimmed.mid(6).trimmed();
                } else if (trimmed.startsWith(u"Description: "_s)) {
                    desc = trimmed.mid(13).trimmed();
                } else if (trimmed.startsWith(u"Mute: "_s)) {
                    muted = (trimmed.mid(6).trimmed() == u"yes"_s);
                } else if (trimmed.startsWith(u"Volume: "_s) && trimmed.contains(u"%"_s)) {
                    QRegularExpression regex(u"(\\d+)%"_s);
                    auto match = regex.match(trimmed);
                    if (match.hasMatch()) {
                        vol = match.captured(1).toInt();
                    }
                }
            }

            if (!name.isEmpty() && !name.endsWith(u".monitor"_s)) {
                if (desc.isEmpty()) desc = name;
                bool isDefault = (name == m_defaultSource);
                if (isDefault) {
                    m_sourceVolume = vol;
                    m_sourceMuted = muted;
                }

                QVariantMap item;
                item[u"name"_s] = name;
                item[u"description"_s] = desc;
                item[u"volume"_s] = vol;
                item[u"muted"_s] = muted;
                item[u"isDefault"_s] = isDefault;
                item[u"icon"_s] = u"audio-input-microphone"_s;
                sourcesList.append(item);
            }
        }
        m_sources = sourcesList;
    }
}

void AudioMaster::parseSinkInputs()
{
    QProcess proc;
    proc.start(QStringLiteral("pactl"), {QStringLiteral("list"), QStringLiteral("sink-inputs")});
    if (!proc.waitForFinished(1500)) {
        return;
    }

    const QString out = QString::fromUtf8(proc.readAllStandardOutput());
    const QStringList blocks = out.split(u"Sink Input #"_s, Qt::SkipEmptyParts);
    QVariantList appList;

    for (const QString &block : blocks) {
        int id = 0;
        QString appName;
        QString binary;
        QString iconName = u"applications-multimedia"_s;
        int vol = 100;
        bool muted = false;
        bool corked = false;

        const QStringList lines = block.split(u"\n"_s);
        if (!lines.isEmpty()) {
            id = lines[0].trimmed().toInt();
        }

        for (const QString &line : lines) {
            const QString trimmed = line.trimmed();
            if (trimmed.startsWith(u"Mute: "_s)) {
                muted = (trimmed.mid(6).trimmed() == u"yes"_s);
            } else if (trimmed.startsWith(u"Corked: "_s)) {
                corked = (trimmed.mid(8).trimmed() == u"yes"_s);
            } else if (trimmed.startsWith(u"Volume: "_s) && trimmed.contains(u"%"_s)) {
                QRegularExpression regex(u"(\\d+)%"_s);
                auto match = regex.match(trimmed);
                if (match.hasMatch()) {
                    vol = match.captured(1).toInt();
                }
            } else if (trimmed.startsWith(u"application.name = "_s)) {
                appName = trimmed.mid(19).remove(QChar('"'));
            } else if (trimmed.startsWith(u"application.process.binary = "_s)) {
                binary = trimmed.mid(29).remove(QChar('"'));
            } else if (trimmed.startsWith(u"application.icon_name = "_s)) {
                iconName = trimmed.mid(24).remove(QChar('"'));
            }
        }

        if (appName.isEmpty() && !binary.isEmpty()) {
            appName = binary;
        }

        if (!appName.isEmpty() && id > 0) {
            if (binary.contains(u"spotify"_s, Qt::CaseInsensitive) || appName.contains(u"spotify"_s, Qt::CaseInsensitive)) {
                iconName = u"spotify"_s;
            } else if (binary.contains(u"firefox"_s, Qt::CaseInsensitive) || binary.contains(u"floorp"_s, Qt::CaseInsensitive)) {
                iconName = u"firefox"_s;
            } else if (binary.contains(u"chrome"_s, Qt::CaseInsensitive) || binary.contains(u"chromium"_s, Qt::CaseInsensitive)) {
                iconName = u"google-chrome"_s;
            } else if (binary.contains(u"discord"_s, Qt::CaseInsensitive) || binary.contains(u"vesktop"_s, Qt::CaseInsensitive)) {
                iconName = u"discord"_s;
            }

            QVariantMap item;
            item[u"id"_s] = id;
            item[u"appName"_s] = appName;
            item[u"binary"_s] = binary;
            item[u"iconName"_s] = iconName;
            item[u"volume"_s] = vol;
            item[u"muted"_s] = muted;
            item[u"playing"_s] = !corked;
            appList.append(item);
        }
    }

    m_appStreams = appList;
}

void AudioMaster::setDefaultSink(const QString &sinkName)
{
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-default-sink"), sinkName});
    m_defaultSink = sinkName;
    QTimer::singleShot(200, this, &AudioMaster::refresh);
}

void AudioMaster::setSinkVolume(int percent)
{
    percent = qBound(0, percent, 150);
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-sink-volume"), u"@DEFAULT_SINK@"_s, QString::number(percent) + u"%"_s});
    m_sinkVolume = percent;
    Q_EMIT changed();
}

void AudioMaster::toggleSinkMute()
{
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-sink-mute"), u"@DEFAULT_SINK@"_s, u"toggle"_s});
    m_sinkMuted = !m_sinkMuted;
    Q_EMIT changed();
}

void AudioMaster::setDefaultSource(const QString &sourceName)
{
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-default-source"), sourceName});
    m_defaultSource = sourceName;
    QTimer::singleShot(200, this, &AudioMaster::refresh);
}

void AudioMaster::setSourceVolume(int percent)
{
    percent = qBound(0, percent, 100);
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-source-volume"), u"@DEFAULT_SOURCE@"_s, QString::number(percent) + u"%"_s});
    m_sourceVolume = percent;
    Q_EMIT changed();
}

void AudioMaster::toggleSourceMute()
{
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-source-mute"), u"@DEFAULT_SOURCE@"_s, u"toggle"_s});
    m_sourceMuted = !m_sourceMuted;
    Q_EMIT changed();
}

void AudioMaster::setAppVolume(int streamId, int percent)
{
    percent = qBound(0, percent, 150);
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-sink-input-volume"), QString::number(streamId), QString::number(percent) + u"%"_s});
    QTimer::singleShot(100, this, &AudioMaster::parseSinkInputs);
}

void AudioMaster::toggleAppMute(int streamId)
{
    QProcess::startDetached(QStringLiteral("pactl"), {QStringLiteral("set-sink-input-mute"), QString::number(streamId), u"toggle"_s});
    QTimer::singleShot(100, this, &AudioMaster::parseSinkInputs);
}
