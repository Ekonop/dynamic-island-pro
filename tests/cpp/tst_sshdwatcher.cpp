#include "sshdwatcher.h"

#include <QTest>

class TstSshdWatcher : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void acceptedPublickey()
    {
        const QVariantMap event = SshdWatcher::parseAccepted(
            QStringLiteral("Accepted publickey for vansh from 100.80.151.94 port 45120 "
                           "ssh2: ED25519 SHA256:ymvJV3qPnyBagaTPNHho2D++qNLfVPgIZLZUJtoKaaE"));
        QCOMPARE(event.value(QStringLiteral("method")).toString(), QStringLiteral("publickey"));
        QCOMPARE(event.value(QStringLiteral("user")).toString(), QStringLiteral("vansh"));
        QCOMPARE(event.value(QStringLiteral("ip")).toString(), QStringLiteral("100.80.151.94"));
        QCOMPARE(event.value(QStringLiteral("port")).toInt(), 45120);
        QCOMPARE(event.value(QStringLiteral("keyType")).toString(), QStringLiteral("ED25519"));
        QCOMPARE(event.value(QStringLiteral("fingerprint")).toString(),
                 QStringLiteral("SHA256:ymvJV3qPnyBagaTPNHho2D++qNLfVPgIZLZUJtoKaaE"));
    }

    void acceptedPassword()
    {
        const QVariantMap event = SshdWatcher::parseAccepted(
            QStringLiteral("Accepted password for vansh from 192.168.1.20 port 51234 ssh2"));
        QCOMPARE(event.value(QStringLiteral("method")).toString(), QStringLiteral("password"));
        QVERIFY(event.value(QStringLiteral("fingerprint")).toString().isEmpty());
    }

    void failedAndInvalid()
    {
        QVariantMap event = SshdWatcher::parseFailed(
            QStringLiteral("Failed password for invalid user admin from 203.0.113.9 port 40000 ssh2"));
        QCOMPARE(event.value(QStringLiteral("user")).toString(), QStringLiteral("admin"));
        QCOMPARE(event.value(QStringLiteral("ip")).toString(), QStringLiteral("203.0.113.9"));

        event = SshdWatcher::parseFailed(
            QStringLiteral("Invalid user ekonop from 100.80.151.94 port 59732"));
        QCOMPARE(event.value(QStringLiteral("method")).toString(), QStringLiteral("invalid user"));
        QCOMPARE(event.value(QStringLiteral("port")).toInt(), 59732);
    }

    void closedVariants()
    {
        QVariantMap event = SshdWatcher::parseClosed(
            QStringLiteral("Disconnected from user vansh 100.80.151.94 port 45120"));
        QCOMPARE(event.value(QStringLiteral("ip")).toString(), QStringLiteral("100.80.151.94"));
        QCOMPARE(event.value(QStringLiteral("port")).toInt(), 45120);

        event = SshdWatcher::parseClosed(
            QStringLiteral("Connection closed by authenticating user vansh 10.0.0.5 port 2200 [preauth]"));
        QCOMPARE(event.value(QStringLiteral("user")).toString(), QStringLiteral("vansh"));
        QCOMPARE(event.value(QStringLiteral("port")).toInt(), 2200);

        event = SshdWatcher::parseClosed(
            QStringLiteral("pam_unix(sshd:session): session closed for user vansh"));
        QCOMPARE(event.value(QStringLiteral("user")).toString(), QStringLiteral("vansh"));
        QCOMPARE(event.value(QStringLiteral("port")).toInt(), 0);
    }

    void unrelatedLinesAreIgnored()
    {
        QVERIFY(SshdWatcher::parseAccepted(QStringLiteral("Server listening on 0.0.0.0 port 22.")).isEmpty());
        QVERIFY(SshdWatcher::parseFailed(QStringLiteral("pam_unix(sshd:session): session opened for user vansh")).isEmpty());
        QVERIFY(SshdWatcher::parseClosed(QStringLiteral("Accepted publickey for vansh from 1.2.3.4 port 5 ssh2")).isEmpty());
    }

    void ssLines()
    {
        QVariantMap row = SshdWatcher::parseSsLine(
            QStringLiteral("ESTAB 0 7832 100.88.117.108:22 100.80.151.94:42588"));
        QCOMPARE(row.value(QStringLiteral("state")).toString(), QStringLiteral("ESTAB"));
        QCOMPARE(row.value(QStringLiteral("peerIp")).toString(), QStringLiteral("100.80.151.94"));
        QCOMPARE(row.value(QStringLiteral("peerPort")).toInt(), 42588);

        row = SshdWatcher::parseSsLine(
            QStringLiteral("LISTEN 0 128 0.0.0.0:22 0.0.0.0:*"));
        QCOMPARE(row.value(QStringLiteral("state")).toString(), QStringLiteral("LISTEN"));
        QCOMPARE(row.value(QStringLiteral("peerIp")).toString(), QStringLiteral("0.0.0.0"));
        QCOMPARE(row.value(QStringLiteral("peerPort")).toInt(), 0);
        QVERIFY(SshdWatcher::parseSsLine(QStringLiteral("ESTAB 0")).isEmpty());

        row = SshdWatcher::parseSsLine(
            QStringLiteral("ESTAB 0 0 [fd7a:115c:a1e0::1]:22 [fd7a:115c:a1e0::2]:51000"));
        QCOMPARE(row.value(QStringLiteral("peerIp")).toString(), QStringLiteral("fd7a:115c:a1e0::2"));
        QCOMPARE(row.value(QStringLiteral("peerPort")).toInt(), 51000);
    }

    void fingerprintMatchesSshKeygenFormat()
    {
        // SHA256 of the decoded blob, base64, padding stripped — as ssh-keygen -lf prints.
        QCOMPARE(SshdWatcher::fingerprintForKeyBlob(QStringLiteral("dGVzdA==")),
                 QStringLiteral("SHA256:n4bQgYhMfWWaL+qgxVrQFaO/TxsrC4Is0V1sFbDwCgg"));
        QVERIFY(SshdWatcher::fingerprintForKeyBlob(QString()).isEmpty());
    }

    void durations()
    {
        QCOMPARE(SshdWatcher::durationText(-1), QStringLiteral("—"));
        QCOMPARE(SshdWatcher::durationText(0), QStringLiteral("0s"));
        QCOMPARE(SshdWatcher::durationText(42), QStringLiteral("42s"));
        QCOMPARE(SshdWatcher::durationText(59), QStringLiteral("59s"));
        QCOMPARE(SshdWatcher::durationText(60), QStringLiteral("1m 00s"));
        QCOMPARE(SshdWatcher::durationText(125), QStringLiteral("2m 05s"));
        QCOMPARE(SshdWatcher::durationText(3599), QStringLiteral("59m 59s"));
        QCOMPARE(SshdWatcher::durationText(3600), QStringLiteral("1h 00m"));
        QCOMPARE(SshdWatcher::durationText(3725), QStringLiteral("1h 02m"));
        QCOMPARE(SshdWatcher::durationText(86399), QStringLiteral("23h 59m"));
        QCOMPARE(SshdWatcher::durationText(86400), QStringLiteral("1d 0h"));
        QCOMPARE(SshdWatcher::durationText(90000), QStringLiteral("1d 1h"));
    }

    void identityKeysAndRelativeText()
    {
        QCOMPARE(SshdWatcher::canonicalIdentityKey(QStringLiteral("  ")), QString());
        QCOMPARE(SshdWatcher::canonicalIdentityKey(QStringLiteral("SHA256:abc123")),
                 QStringLiteral("fingerprint:SHA256:abc123"));
        QCOMPARE(SshdWatcher::canonicalIdentityKey(QStringLiteral("100.80.151.94")),
                 QStringLiteral("ip:100.80.151.94"));
        QCOMPARE(SshdWatcher::canonicalIdentityKey(QStringLiteral("laptop-key")),
                 QStringLiteral("key:laptop-key"));
        QCOMPARE(SshdWatcher::canonicalIdentityKey(QStringLiteral("fingerprint:")), QString());

        QCOMPARE(SshdWatcher::identityKeyForParts(
                     QStringLiteral("SHA256:fp"), QStringLiteral("comment"), QStringLiteral("1.2.3.4")),
                 QStringLiteral("fingerprint:SHA256:fp"));
        QCOMPARE(SshdWatcher::identityKeyForParts(
                     QString(), QStringLiteral("comment"), QStringLiteral("1.2.3.4")),
                 QStringLiteral("key:comment"));
        QCOMPARE(SshdWatcher::identityKeyForParts(
                     QString(), QString(), QStringLiteral("1.2.3.4")),
                 QStringLiteral("ip:1.2.3.4"));

        const QDateTime now(QDate(2026, 12, 29), QTime(12, 0, 0));
        QCOMPARE(SshdWatcher::relativeText(QDateTime(), now), QStringLiteral("unknown start"));
        QCOMPARE(SshdWatcher::relativeText(now.addSecs(-10), now), QStringLiteral("just now"));
        QCOMPARE(SshdWatcher::relativeText(now.addSecs(-180), now), QStringLiteral("3m ago"));
        QCOMPARE(SshdWatcher::relativeText(now.addSecs(-7200), now), QStringLiteral("2h ago"));
        QCOMPARE(SshdWatcher::relativeText(now.addDays(-2), now), QStringLiteral("2d ago"));
        QCOMPARE(SshdWatcher::relativeText(now.addDays(-9), now), QStringLiteral("20 Dec"));
    }
};

QTEST_MAIN(TstSshdWatcher)
#include "tst_sshdwatcher.moc"
