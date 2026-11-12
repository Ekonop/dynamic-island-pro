#pragma once

#include <QWidget>

class QLabel;
class QTimer;

// A small floating bubble that pops out of the island to show text received from ZapFast.
class ZapfastBubble : public QWidget
{
    Q_OBJECT

public:
    explicit ZapfastBubble(QWidget *parent = nullptr);
    ~ZapfastBubble() override = default;

    // Show a new message in the bubble; resets the auto-hide timer.
    void showMessage(const QString &sender, const QString &text);

private:
    void positionOnScreen();

    QLabel *m_label = nullptr;
    QTimer *m_hideTimer = nullptr;
};
