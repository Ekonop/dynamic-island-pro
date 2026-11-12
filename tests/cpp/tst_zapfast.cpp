#include "zapfastwatcher.h"

#include <QTest>

class TestZapfast : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void isZapfast()
    {
        QVERIFY(ZapfastWatcher::isZapfast(QStringLiteral("ZapFast"), QString(), QString()));
        QVERIFY(ZapfastWatcher::isZapfast(QString(), QStringLiteral("zapfast"), QString()));
        QVERIFY(!ZapfastWatcher::isZapfast(QStringLiteral("Discord"), QStringLiteral("discord"), QString()));
    }

    void bubbleText()
    {
        QCOMPARE(ZapfastWatcher::bubbleText(QStringLiteral("Alice"), QStringLiteral("hi")), QStringLiteral("Alice — hi"));
        QCOMPARE(ZapfastWatcher::bubbleText(QString(), QStringLiteral("hi")), QStringLiteral("hi"));
        QCOMPARE(ZapfastWatcher::bubbleText(QStringLiteral("Alice"), QString()), QStringLiteral("Alice"));
    }

    void makeBubble()
    {
        const QVariantMap b = ZapfastWatcher::makeBubble(QStringLiteral("ZapFast"), QStringLiteral("Bob"), QStringLiteral("hello"));
        QCOMPARE(b.value(QStringLiteral("sender")).toString(), QStringLiteral("Bob"));
        QCOMPARE(b.value(QStringLiteral("text")).toString(), QStringLiteral("hello"));
    }
};

QTEST_MAIN(TestZapfast)
#include "tst_zapfast.moc"
