#include <QTest>
#include <QSignalSpy>
#include "spotcalc.h"

class tst_SpotCalc : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void testBasicMath();
    void testProgrammerBases();
    void testUnitConversions();
    void testHistory();
};

void tst_SpotCalc::testBasicMath()
{
    SpotCalc calc;
    calc.setInput(QStringLiteral("2 + 2 * 10"));
    QCOMPARE(calc.result(), QStringLiteral("22"));
    QVERIFY(calc.isValid());

    calc.setInput(QStringLiteral("sqrt(16) + pow(2, 3)"));
    QCOMPARE(calc.result(), QStringLiteral("12"));

    calc.setInput(QStringLiteral("sin(0) + cos(0)"));
    QCOMPARE(calc.result(), QStringLiteral("1"));
}

void tst_SpotCalc::testProgrammerBases()
{
    SpotCalc calc;
    calc.setInput(QStringLiteral("255 in hex"));
    QCOMPARE(calc.result(), QStringLiteral("0xFF"));

    calc.setInput(QStringLiteral("255 in bin"));
    QCOMPARE(calc.result(), QStringLiteral("0b11111111"));

    calc.setInput(QStringLiteral("255 in oct"));
    QCOMPARE(calc.result(), QStringLiteral("0o377"));

    calc.setInput(QStringLiteral("0xFF"));
    QCOMPARE(calc.result(), QStringLiteral("255"));
}

void tst_SpotCalc::testUnitConversions()
{
    SpotCalc calc;
    calc.setInput(QStringLiteral("10 km in miles"));
    QVERIFY(calc.isValid());
    QVERIFY(calc.subtext().contains(QStringLiteral("miles")));

    calc.setInput(QStringLiteral("100 kg in lbs"));
    QVERIFY(calc.isValid());
    QVERIFY(calc.subtext().contains(QStringLiteral("lbs")));

    calc.setInput(QStringLiteral("1024 mb in gb"));
    QVERIFY(calc.isValid());
    QCOMPARE(calc.result(), QStringLiteral("1"));
}

void tst_SpotCalc::testHistory()
{
    SpotCalc calc;
    calc.setInput(QStringLiteral("50 * 2"));

    QVERIFY(!calc.history().isEmpty());
    QVariantMap item = calc.history().first().toMap();
    QCOMPARE(item["expr"].toString(), QStringLiteral("50 * 2"));
    QCOMPARE(item["result"].toString(), QStringLiteral("100"));

    calc.clearHistory();
    QVERIFY(calc.history().isEmpty());
}

QTEST_MAIN(tst_SpotCalc)
#include "tst_spotcalc.moc"
