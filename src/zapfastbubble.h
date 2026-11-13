#pragma once

#include <QImage>
#include <QPointF>
#include <QString>
#include <QTimer>
#include <QWidget>

#include <QVector>

// A soft puff-cloud that forms out of the island/notch to show a ZapFast
// notification. It is a layer-shell surface anchored below the notch, sits
// under the island's panel layer, and stays idle until a message arrives.
class ZapfastBubble : public QWidget
{
    Q_OBJECT
    Q_PROPERTY(double grow READ grow WRITE setGrow NOTIFY growChanged)

public:
    explicit ZapfastBubble(QObject *parent = nullptr);
    ~ZapfastBubble() override;

    // Show a new message in the cloud; it forms from the notch, holds, retracts.
    void showMessage(const QString &sender, const QString &text);

    double grow() const { return m_grow; }
    void setGrow(double value);

    // Fallback notch-bottom margin (overridden by island shape config at runtime).
    static constexpr int kIslandBottom = 34;

protected:
    void paintEvent(QPaintEvent *event) override;
    void mousePressEvent(QMouseEvent *event) override;
    void showEvent(QShowEvent *event) override;

Q_SIGNALS:
    void growChanged();
    // The bubble was clicked; the app behind it should come forward.
    void activated();

private:
    struct Lobe {
        QPointF offset;   // Relative to the notch's bottom edge (anchor).
        qreal radius;
        qreal delay;
    };

    void ensureLayerShell();
    void applyInputRegion();
    void tick();
    void finishCycle();
    void readNotchFromConfig();
    static const QVector<Lobe> &lobes();

    QPointF m_anchor;      // Notch bottom edge, in this surface's coordinates.
    int m_notchTop = 0;    // Where the surface starts on screen (notch bottom).
    QImage m_puffShadow;
    QImage m_puffUnder;
    QImage m_puffBody;
    QTimer m_timer;
    qint64 m_start = 0;

    bool m_active = false;
    bool m_layerReady = false;
    double m_holdSeconds = 5.0;
    double m_grow = 0.0;
    double m_cloudDrop = 160.0;

    QString m_sender;
    QString m_text;
};
