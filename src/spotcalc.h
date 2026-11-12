#pragma once

#include <QObject>
#include <QStringList>
#include <QVariantList>
#include <qqmlintegration.h>

/**
 * High-speed spot calculation, unit conversion, and programmer base calculator:
 * Evaluates math expressions, units, and number bases with live feedback.
 */
class SpotCalc : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(QString input READ input WRITE setInput NOTIFY inputChanged)
    Q_PROPERTY(QString result READ result NOTIFY resultChanged)
    Q_PROPERTY(QString subtext READ subtext NOTIFY resultChanged)
    Q_PROPERTY(bool isValid READ isValid NOTIFY resultChanged)
    Q_PROPERTY(QVariantList history READ history NOTIFY historyChanged)

public:
    explicit SpotCalc(QObject *parent = nullptr);
    ~SpotCalc() override = default;

    QString input() const { return m_input; }
    void setInput(const QString &text);

    QString result() const { return m_result; }
    QString subtext() const { return m_subtext; }
    bool isValid() const { return m_isValid; }

    QVariantList history() const { return m_history; }

    Q_INVOKABLE void evaluate();
    Q_INVOKABLE void clearHistory();

Q_SIGNALS:
    void inputChanged();
    void resultChanged();
    void historyChanged();

private:
    void calculate(const QString &expr);

    QString m_input;
    QString m_result;
    QString m_subtext;
    bool m_isValid = false;
    QVariantList m_history;
};
