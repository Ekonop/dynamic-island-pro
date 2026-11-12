#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <qqmlintegration.h>

/**
 * Linux Audio Master & Sink Switcher for PipeWire & PulseAudio:
 * - Output sink device switcher (Speakers, Headphones, Bluetooth, HDMI)
 * - Microphone input control & live input gain meter & mute toggle
 * - Per-application volume mixer with live playback detection
 */
class AudioMaster : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QVariantList sinks READ sinks NOTIFY changed)
    Q_PROPERTY(QString defaultSink READ defaultSink NOTIFY changed)
    Q_PROPERTY(int sinkVolume READ sinkVolume NOTIFY changed)
    Q_PROPERTY(bool sinkMuted READ sinkMuted NOTIFY changed)

    Q_PROPERTY(QVariantList sources READ sources NOTIFY changed)
    Q_PROPERTY(QString defaultSource READ defaultSource NOTIFY changed)
    Q_PROPERTY(int sourceVolume READ sourceVolume NOTIFY changed)
    Q_PROPERTY(bool sourceMuted READ sourceMuted NOTIFY changed)
    Q_PROPERTY(qreal micLevel READ micLevel NOTIFY micLevelChanged)

    Q_PROPERTY(QVariantList appStreams READ appStreams NOTIFY changed)

public:
    explicit AudioMaster(QObject *parent = nullptr);
    ~AudioMaster() override = default;

    QVariantList sinks() const { return m_sinks; }
    QString defaultSink() const { return m_defaultSink; }
    int sinkVolume() const { return m_sinkVolume; }
    bool sinkMuted() const { return m_sinkMuted; }

    QVariantList sources() const { return m_sources; }
    QString defaultSource() const { return m_defaultSource; }
    int sourceVolume() const { return m_sourceVolume; }
    bool sourceMuted() const { return m_sourceMuted; }
    qreal micLevel() const { return m_micLevel; }

    QVariantList appStreams() const { return m_appStreams; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setDefaultSink(const QString &sinkName);
    Q_INVOKABLE void setSinkVolume(int percent);
    Q_INVOKABLE void toggleSinkMute();

    Q_INVOKABLE void setDefaultSource(const QString &sourceName);
    Q_INVOKABLE void setSourceVolume(int percent);
    Q_INVOKABLE void toggleSourceMute();

    Q_INVOKABLE void setAppVolume(int streamId, int percent);
    Q_INVOKABLE void toggleAppMute(int streamId);

Q_SIGNALS:
    void changed();
    void micLevelChanged();

private:
    void parseSinksAndSources();
    void parseSinkInputs();

    QTimer m_refreshTimer;
    QTimer m_meterTimer;

    QVariantList m_sinks;
    QString m_defaultSink;
    int m_sinkVolume = 0;
    bool m_sinkMuted = false;

    QVariantList m_sources;
    QString m_defaultSource;
    int m_sourceVolume = 0;
    bool m_sourceMuted = false;
    qreal m_micLevel = 0.0;

    QVariantList m_appStreams;
};
