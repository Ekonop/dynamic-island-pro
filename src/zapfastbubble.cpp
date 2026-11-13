#include "zapfastbubble.h"

#include "pufftexture.h"

#include <LayerShellQt/Window>
#include <QDateTime>
#include <QGuiApplication>
#include <QMouseEvent>
#include <QPainter>
#include <QScreen>
#include <QSettings>
#include <QShowEvent>
#include <QStandardPaths>
#include <QWindow>
#include <cmath>

namespace
{
// One-shot timeline (seconds): form out of the notch, hold with the message,
// then retract back into the notch and go idle.
constexpr double kFormDuration = 1.4;
constexpr double kReturnDuration = 0.9;

double smoothstep(double x)
{
    const double t = std::clamp(x, 0.0, 1.0);
    return t * t * (3.0 - 2.0 * t);
}

// How formed the cloud is, 0..1, for a single triggered notification.
double formation(double elapsedSeconds, double holdSeconds, bool &done)
{
    const double formEnd = kFormDuration;
    const double holdEnd = formEnd + holdSeconds;
    const double returnEnd = holdEnd + kReturnDuration;
    if (elapsedSeconds < formEnd) {
        done = false;
        return smoothstep(elapsedSeconds / kFormDuration);
    }
    if (elapsedSeconds < holdEnd) {
        done = false;
        return 1.0;
    }
    if (elapsedSeconds < returnEnd) {
        done = false;
        return 1.0 - smoothstep((elapsedSeconds - holdEnd) / kReturnDuration);
    }
    done = true;
    return 0.0;
}

// Each puff starts at its own moment, so they emerge one after another.
double puffProgress(double formationAmount, double delay)
{
    delay = std::clamp(delay, 0.0, 0.99);
    return smoothstep((formationAmount - delay) / (1.0 - delay));
}
}

ZapfastBubble::ZapfastBubble(QObject *parent)
    : QWidget(nullptr, Qt::FramelessWindowHint)
{
    setAttribute(Qt::WA_TranslucentBackground);
    setAttribute(Qt::WA_ShowWithoutActivating);
    setWindowFlags(Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint | Qt::WindowDoesNotAcceptFocus);
    setFocusPolicy(Qt::NoFocus);
    setMouseTracking(true);

    // Soft puff textures (shadow, underside, body) generated once.
    m_puffShadow = PuffTexture::create(160, QColor(16, 28, 48));
    m_puffUnder = PuffTexture::create(160, QColor(196, 213, 232));
    m_puffBody = PuffTexture::create(160, QColor(252, 253, 255));

    m_timer.setTimerType(Qt::PreciseTimer);
    m_timer.setInterval(16);
    connect(&m_timer, &QTimer::timeout, this, &ZapfastBubble::tick);
}

ZapfastBubble::~ZapfastBubble()
{
    m_timer.stop();
    if (m_layerReady) {
        hide();
        if (auto *handle = windowHandle())
            handle->destroy();
    }
}

const QVector<ZapfastBubble::Lobe> &ZapfastBubble::lobes()
{
    // Offsets relative to the notch's bottom edge: the cloud hangs below it.
    static const QVector<Lobe> table = {
        {{-118.0, 74.0}, 46.0, 0.14},
        {{-84.0, 48.0}, 53.0, 0.06},
        {{-44.0, 32.0}, 60.0, 0.00},
        {{6.0, 24.0}, 64.0, 0.05},
        {{56.0, 36.0}, 57.0, 0.11},
        {{104.0, 60.0}, 48.0, 0.17},
        {{-62.0, 84.0}, 52.0, 0.10},
        {{0.0, 88.0}, 60.0, 0.03},
        {{62.0, 80.0}, 51.0, 0.15},
    };
    return table;
}

void ZapfastBubble::readNotchFromConfig()
{
    // Derive notch bottom/placement from the island's shape config so the cloud
    // forms out of the same notch the island draws.
    const QString path = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/dynamic-island.conf");
    QSettings settings(path, QSettings::IniFormat);
    settings.beginGroup(QStringLiteral("shape"));
    const double height = settings.value(QStringLiteral("height"), 32).toDouble();
    const double compactWidth = settings.value(QStringLiteral("compactWidth"), 260).toDouble();
    settings.endGroup();

    m_notchTop = qMax(0, int(std::lround(height)));
    m_cloudDrop = 160.0;

    QScreen *screen = QGuiApplication::primaryScreen();
    const QRect available = screen ? screen->geometry() : QRect(0, 0, 1920, 1080);
    // Anchor at the notch's bottom edge, centered on screen (the island is centered).
    m_anchor = QPointF(available.width() / 2.0, 0.0);
    Q_UNUSED(compactWidth);
}

void ZapfastBubble::ensureLayerShell()
{
    if (m_layerReady)
        return;
    readNotchFromConfig();

    QScreen *screen = QGuiApplication::primaryScreen();
    const QRect available = screen ? screen->geometry() : QRect(0, 0, 1920, 1080);
    const int surfaceHeight = qMin(available.height() - m_notchTop, int(std::lround(m_cloudDrop + 90.0)));
    setGeometry(QRect(available.left(), m_notchTop, available.width(), surfaceHeight));

    // Native window must exist before configuring layer-shell.
    if (!windowHandle())
        create();
    auto *handle = windowHandle();
    if (!handle)
        return;

    auto *layer = LayerShellQt::Window::get(handle);
    layer->setScope(QStringLiteral("dynamic-island-bubble"));
    // Below the island's Overlay-layer panel so the island keeps focus/input on top.
    layer->setLayer(LayerShellQt::Window::LayerTop);
    layer->setAnchors(LayerShellQt::Window::Anchors(LayerShellQt::Window::AnchorTop)
                       | LayerShellQt::Window::AnchorLeft | LayerShellQt::Window::AnchorRight);
    layer->setExclusiveZone(-1);
    layer->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivityNone);
    layer->setActivateOnShow(false);
    layer->setMargins(QMargins(0, m_notchTop, 0, 0));
    if (screen)
        layer->setScreen(screen);

    applyInputRegion();
    m_layerReady = true;
}

void ZapfastBubble::applyInputRegion()
{
    auto *handle = windowHandle();
    if (!handle)
        return;
    if (m_active) {
        // Make the cloud area clickable so a tap brings ZapFast forward; the
        // rest of the surface stays click-through.
        const int w = 360;
        const int h = 170;
        const int x = int(m_anchor.x()) - w / 2;
        const int y = 0;
        handle->setMask(QRegion(x, y, w, h));
    } else {
        // 1x1 mask: keeps the idle surface from taking input across its extent.
        handle->setMask(QRegion(0, 0, 1, 1));
    }
}

void ZapfastBubble::showEvent(QShowEvent *event)
{
    QWidget::showEvent(event);
    applyInputRegion();
}

void ZapfastBubble::setGrow(double value)
{
    const double v = std::clamp(value, 0.0, 1.0);
    if (qFuzzyCompare(m_grow, v))
        return;
    m_grow = v;
    Q_EMIT growChanged();
}

void ZapfastBubble::showMessage(const QString &sender, const QString &text)
{
    m_sender = sender.trimmed();
    m_text = text.trimmed();
    m_holdSeconds = 5.0;

    ensureLayerShell();
    m_active = true;
    m_start = QDateTime::currentMSecsSinceEpoch();
    setGrow(0.0);
    show();
    applyInputRegion();
    m_timer.start();
    update();
}

void ZapfastBubble::tick()
{
    update();
}

void ZapfastBubble::finishCycle()
{
    m_active = false;
    m_timer.stop();
    setGrow(0.0);
    applyInputRegion();
    update();
    hide();
}

void ZapfastBubble::paintEvent(QPaintEvent *)
{
    if (!m_active)
        return;

    QPainter painter(this);
    painter.setRenderHint(QPainter::Antialiasing, true);
    painter.setRenderHint(QPainter::SmoothPixmapTransform, true);

    const double elapsed = (QDateTime::currentMSecsSinceEpoch() - m_start) / 1000.0;
    bool done = false;
    const double amount = formation(elapsed, m_holdSeconds, done);
    if (done) {
        QMetaObject::invokeMethod(this, [this] { finishCycle(); }, Qt::QueuedConnection);
        return;
    }
    setGrow(amount);

    // Gentle hover once formed.
    const double hover = std::sin(elapsed * 2.2) * 4.0 * amount;

    struct Pass {
        const QImage *image;
        double dy;
        double scale;
        double alpha;
    };
    const Pass passes[] = {
        {&m_puffShadow, 14.0, 1.22, 0.16},
        {&m_puffUnder, 6.0, 1.02, 0.80},
        {&m_puffBody, -2.0, 0.94, 1.00},
    };

    for (const Pass &pass : passes) {
        for (const Lobe &lobe : lobes()) {
            const double progress = puffProgress(amount, lobe.delay);
            if (progress <= 0.0)
                continue;
            const double travel = progress * progress * (3.0 - 2.0 * progress);
            const double x = m_anchor.x() + lobe.offset.x() * travel;
            const double y = m_anchor.y() + lobe.offset.y() * travel + hover;
            const double radius = lobe.radius * (0.25 + 0.75 * progress);
            const double opacity = smoothstep(progress * 3.0);
            const double r = radius * pass.scale;
            const QRectF target(x - r, y - r + pass.dy, r * 2.0, r * 2.0);
            painter.setOpacity(opacity * pass.alpha);
            painter.drawImage(target, *pass.image, QRectF(pass.image->rect()));
        }
    }

    // Draw the ZapFast notification text inside the formed cloud.
    if (!m_sender.isEmpty() || !m_text.isEmpty()) {
        const double textAlpha = std::clamp((amount - 0.55) / 0.35, 0.0, 1.0);
        if (textAlpha > 0.01) {
            painter.setOpacity(textAlpha);
            const int boxW = qMin(320, 260);
            const QRect textBox(int(m_anchor.x() - boxW / 2.0), 28, boxW, 110);

            QFont senderFont = font();
            senderFont.setPixelSize(13);
            senderFont.setBold(true);
            painter.setFont(senderFont);
            painter.setPen(QColor(20, 28, 40, 235));
            const QString sender = m_sender.isEmpty() ? QStringLiteral("ZapFast") : m_sender;
            painter.drawText(textBox, Qt::AlignHCenter | Qt::AlignTop | Qt::TextSingleLine, sender);

            QFont bodyFont = font();
            bodyFont.setPixelSize(12);
            bodyFont.setBold(false);
            painter.setFont(bodyFont);
            painter.setPen(QColor(30, 38, 52, 210));
            const QRect bodyBox(textBox.left(), textBox.top() + 20, textBox.width(), textBox.height() - 20);
            painter.drawText(bodyBox, Qt::AlignHCenter | Qt::AlignTop | Qt::TextWordWrap, m_text);
        }
    }
}

void ZapfastBubble::mousePressEvent(QMouseEvent *event)
{
    QWidget::mousePressEvent(event);
    Q_EMIT activated();
}
