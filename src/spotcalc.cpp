#include "spotcalc.h"

#include <QJSEngine>
#include <QRegularExpression>

using namespace Qt::StringLiterals;

SpotCalc::SpotCalc(QObject *parent)
    : QObject(parent)
{
}

void SpotCalc::setInput(const QString &text)
{
    if (m_input == text) return;
    m_input = text;
    Q_EMIT inputChanged();
    evaluate();
}

void SpotCalc::evaluate()
{
    const QString query = m_input.trimmed();
    if (query.isEmpty()) {
        m_result.clear();
        m_subtext.clear();
        m_isValid = false;
        Q_EMIT resultChanged();
        return;
    }

    calculate(query);
}

void SpotCalc::calculate(const QString &expr)
{
    // Check Programmer base conversions: e.g. "0x2A" or "0b101010" or "42 in hex"
    QRegularExpression hexInDec(u"^0x([0-9a-fA-F]+)$"_s);
    auto hexMatch = hexInDec.match(expr);
    if (hexMatch.hasMatch()) {
        bool ok = false;
        qulonglong val = hexMatch.captured(1).toULongLong(&ok, 16);
        if (ok) {
            m_result = QString::number(val);
            m_subtext = QStringLiteral("Hex 0x%1 = Dec %2 = Bin 0b%3").arg(hexMatch.captured(1).toUpper(), QString::number(val), QString::number(val, 2));
            m_isValid = true;
            Q_EMIT resultChanged();
            return;
        }
    }

    QRegularExpression binInDec(u"^0b([01]+)$"_s);
    auto binMatch = binInDec.match(expr);
    if (binMatch.hasMatch()) {
        bool ok = false;
        qulonglong val = binMatch.captured(1).toULongLong(&ok, 2);
        if (ok) {
            m_result = QString::number(val);
            m_subtext = QStringLiteral("Bin 0b%1 = Dec %2 = Hex 0x%3").arg(binMatch.captured(1), QString::number(val), QString::number(val, 16).toUpper());
            m_isValid = true;
            Q_EMIT resultChanged();
            return;
        }
    }

    // Check "X in hex" or "X in bin" or "X in dec"
    QRegularExpression toBase(u"^(\\d+)\\s+in\\s+(hex|bin|oct|dec)$"_s, QRegularExpression::CaseInsensitiveOption);
    auto baseMatch = toBase.match(expr);
    if (baseMatch.hasMatch()) {
        qulonglong val = baseMatch.captured(1).toULongLong();
        QString targetBase = baseMatch.captured(2).toLower();
        if (targetBase == u"hex"_s) {
            m_result = u"0x"_s + QString::number(val, 16).toUpper();
            m_subtext = QStringLiteral("%1 in Hexadecimal").arg(val);
        } else if (targetBase == u"bin"_s) {
            m_result = u"0b"_s + QString::number(val, 2);
            m_subtext = QStringLiteral("%1 in Binary").arg(val);
        } else if (targetBase == u"oct"_s) {
            m_result = u"0o"_s + QString::number(val, 8);
            m_subtext = QStringLiteral("%1 in Octal").arg(val);
        } else {
            m_result = QString::number(val);
            m_subtext = QStringLiteral("%1 in Decimal").arg(val);
        }
        m_isValid = true;
        Q_EMIT resultChanged();
        return;
    }

    // Unit conversions (e.g. "X km in miles", "X gb in mb", "X c in f")
    QRegularExpression unitConv(u"^([0-9.]+)\\s*([a-zA-Z]+)\\s+(?:in|to)\\s+([a-zA-Z]+)$"_s);
    auto unitMatch = unitConv.match(expr);
    if (unitMatch.hasMatch()) {
        double val = unitMatch.captured(1).toDouble();
        QString from = unitMatch.captured(2).toLower();
        QString to = unitMatch.captured(3).toLower();

        double res = 0;
        bool matched = false;

        if ((from == u"km"_s || from == u"kilometers"_s) && (to == u"miles"_s || to == u"mi"_s)) {
            res = val * 0.621371;
            matched = true;
        } else if ((from == u"miles"_s || from == u"mi"_s) && (to == u"km"_s || to == u"kilometers"_s)) {
            res = val * 1.60934;
            matched = true;
        } else if ((from == u"gb"_s) && (to == u"mb"_s)) {
            res = val * 1024.0;
            matched = true;
        } else if ((from == u"mb"_s) && (to == u"gb"_s)) {
            res = val / 1024.0;
            matched = true;
        } else if ((from == u"tb"_s) && (to == u"gb"_s)) {
            res = val * 1024.0;
            matched = true;
        } else if ((from == u"gb"_s) && (to == u"tb"_s)) {
            res = val / 1024.0;
            matched = true;
        } else if ((from == u"kg"_s) && (to == u"lbs"_s || to == u"lb"_s)) {
            res = val * 2.20462;
            matched = true;
        } else if ((from == u"lbs"_s || from == u"lb"_s) && (to == u"kg"_s)) {
            res = val / 2.20462;
            matched = true;
        } else if (from == u"c"_s && to == u"f"_s) {
            res = (val * 9.0 / 5.0) + 32.0;
            matched = true;
        } else if (from == u"f"_s && to == u"c"_s) {
            res = (val - 32.0) * 5.0 / 9.0;
            matched = true;
        }

        if (matched) {
            m_result = QString::number(std::round(res * 1000.0) / 1000.0);
            m_subtext = QStringLiteral("%1 %2 = %3 %4").arg(QString::number(val), from, m_result, to);
            m_isValid = true;
            Q_EMIT resultChanged();
            return;
        }
    }

    // Standard Math via QJSEngine
    QString cleanExpr = expr;
    cleanExpr.replace(u"^"_s, u"**"_s);
    cleanExpr.replace(u"×"_s, u"*"_s);
    cleanExpr.replace(u"÷"_s, u"/"_s);

    QJSEngine engine;
    QJSValue res = engine.evaluate(QStringLiteral("with(Math){ (%1) }").arg(cleanExpr));

    if (!res.isError() && res.isNumber()) {
        double num = res.toNumber();
        if (std::isnan(num) || std::isinf(num)) {
            m_isValid = false;
        } else {
            m_result = QString::number(num, 'g', 10);
            m_subtext = QStringLiteral("= %1").arg(m_result);
            m_isValid = true;

            // Add to history
            QVariantMap histItem;
            histItem[u"expr"_s] = expr;
            histItem[u"result"_s] = m_result;
            if (m_history.isEmpty() || m_history.first().toMap()[u"expr"_s] != expr) {
                m_history.prepend(histItem);
                if (m_history.size() > 20) m_history.removeLast();
                Q_EMIT historyChanged();
            }
        }
    } else {
        m_isValid = false;
    }

    Q_EMIT resultChanged();
}

void SpotCalc::clearHistory()
{
    m_history.clear();
    Q_EMIT historyChanged();
}
