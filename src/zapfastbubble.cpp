#include "zapfastbubble.h"

#include <QApplication>
#include <QGuiApplication>
#include <QLabel>
#include <QScreen>
#include <QTimer>
#include <QVBoxLayout>

ZapfastBubble::ZapfastBubble(QWidget *parent)
    : QWidget(parent, Qt::Tool | Qt::FramelessWindowHint | Qt::WindowStaysOnTopHint)
{
    setAttribute(Qt::WA_TranslucentBackground);
    setAttribute(Qt::WA_ShowWithoutActivating);

    auto *layout = new QVBoxLayout(this);
    layout->setContentsMargins(14, 10, 14, 10);

    m_label = new QLabel(this);
    m_label->setWordWrap(true);
    m_label->setMaximumWidth(320);
    m_label->setStyleSheet(QStringLiteral("color: #ffffff; font-size: 13px;"));
    layout->addWidget(m_label);

    setStyleSheet(QStringLiteral(
        "ZapfastBubble { background: rgba(20, 20, 24, 220); border-radius: 16px; }"));

    m_hideTimer = new QTimer(this);
    m_hideTimer->setSingleShot(true);
    connect(m_hideTimer, &QTimer::timeout, this, &QWidget::hide);

    hide();
}

void ZapfastBubble::showMessage(const QString &sender, const QString &text)
{
    const QString display = sender.trimmed().isEmpty()
        ? text.trimmed()
        : (sender.trimmed() + QStringLiteral(": ") + text.trimmed());
    m_label->setText(display.isEmpty() ? QStringLiteral("New message") : display);
    adjustSize();
    positionOnScreen();
    show();
    raise();
    m_hideTimer->start(5000);
}

void ZapfastBubble::positionOnScreen()
{
    QScreen *screen = QGuiApplication::primaryScreen();
    if (!screen)
        return;
    const QRect g = screen->availableGeometry();
    const int x = g.center().x() - width() / 2;
    const int y = g.top() + 44;
    move(x, y);
}
