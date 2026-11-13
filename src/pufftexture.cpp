#include "pufftexture.h"

#include <QPainter>
#include <QRadialGradient>

#include <cmath>

QImage PuffTexture::create(int size, const QColor &color)
{
    QImage image(size, size, QImage::Format_ARGB32_Premultiplied);
    image.fill(Qt::transparent);

    QPainter painter(&image);
    painter.setRenderHint(QPainter::Antialiasing, true);

    // The fade from the middle to the edge gives the puff its soft, cloudy look.
    // The solid middle and the transparent edge are what make several puffs blend
    // into one cloud when they are drawn on top of each other.
    const qreal center = size / 2.0;
    QRadialGradient gradient(center, center, center);
    QColor inner = color;
    inner.setAlphaF(0.96);
    QColor mid = color;
    mid.setAlphaF(0.72);
    QColor edge = color;
    edge.setAlphaF(0.0);
    gradient.setColorAt(0.0, inner);
    gradient.setColorAt(0.55, mid);
    gradient.setColorAt(1.0, edge);

    painter.setPen(Qt::NoPen);
    painter.setBrush(gradient);
    painter.drawEllipse(QRectF(0, 0, size, size));

    return image;
}
