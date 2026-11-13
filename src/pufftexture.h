#pragma once

#include <QColor>
#include <QImage>

// Creates the soft, round puffs the cloud is made of.
//
// The puffs are drawn as images with a radial fade (solid in the middle,
// transparent at the edge), so a single image can be tinted to different shades
// and drawn at different sizes without any image files.
class PuffTexture
{
public:
    // A square puff image of the given size, in the given colour.
    static QImage create(int size, const QColor &color);
};
