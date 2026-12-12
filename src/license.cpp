#include "license.h"
#include "license_pubkey.h"

#include <QByteArray>
#include <QCryptographicHash>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSysInfo>

#ifdef Q_OS_WIN
#include <windows.h>
#include <bcrypt.h>
#endif

namespace {

constexpr int maxTokenLength = 2048;

#ifdef Q_OS_WIN
// ECDSA P-256 / SHA-256 verification through Windows CNG. The signature is the raw 64-byte r||s form.
bool verifySignature(const QByteArray &message, const QByteArray &signature)
{
    if (signature.size() != 64)
        return false;

    BCRYPT_ALG_HANDLE algorithm = nullptr;
    if (BCryptOpenAlgorithmProvider(&algorithm, BCRYPT_ECDSA_P256_ALGORITHM, nullptr, 0) != 0)
        return false;

    BCRYPT_ECCKEY_BLOB header{};
    header.dwMagic = BCRYPT_ECDSA_PUBLIC_P256_MAGIC;
    header.cbKey = 32;
    QByteArray blob(reinterpret_cast<const char *>(&header), int(sizeof(header)));
    blob.append(reinterpret_cast<const char *>(kLicensePublicKeyX), 32);
    blob.append(reinterpret_cast<const char *>(kLicensePublicKeyY), 32);

    bool ok = false;
    BCRYPT_KEY_HANDLE key = nullptr;
    if (BCryptImportKeyPair(algorithm, nullptr, BCRYPT_ECCPUBLIC_BLOB, &key,
                            reinterpret_cast<PUCHAR>(blob.data()), ULONG(blob.size()), 0) == 0) {
        QByteArray digest = QCryptographicHash::hash(message, QCryptographicHash::Sha256);
        QByteArray sig = signature;
        ok = BCryptVerifySignature(key, nullptr, reinterpret_cast<PUCHAR>(digest.data()),
                                   ULONG(digest.size()), reinterpret_cast<PUCHAR>(sig.data()),
                                   ULONG(sig.size()), 0) == 0;
        BCryptDestroyKey(key);
    }
    BCryptCloseAlgorithmProvider(algorithm, 0);
    return ok;
}
#endif

bool decodeBase64Url(const QByteArray &input, QByteArray &output)
{
    const auto result = QByteArray::fromBase64Encoding(
        input, QByteArray::Base64UrlEncoding | QByteArray::AbortOnBase64DecodingErrors);
    if (!result)
        return false;
    output = result.decoded;
    return true;
}

QString normalizedCode(QString code)
{
    code.remove(QLatin1Char('-')).remove(QLatin1Char(' '));
    return code.toUpper();
}

} // namespace

namespace License {

RevocationList verifyRevocations(const QByteArray &raw, qint64 now)
{
#ifndef Q_OS_WIN
    Q_UNUSED(raw);
    Q_UNUSED(now);
    return {};
#else
    if (raw.size() > maxRevocationBytes)
        return {};
    const auto parts = raw.trimmed().split('.');
    QByteArray payload, signature;
    if (parts.size() != 3 || parts[0] != "PVOPREVOKE1"
        || !decodeBase64Url(parts[1], payload) || !decodeBase64Url(parts[2], signature)
        || !verifySignature(parts[0] + '.' + parts[1], signature))
        return {};

    const auto claims = QJsonDocument::fromJson(payload).object();
    const auto issued = claims.value(QStringLiteral("issued")).toInteger();
    const auto expires = claims.value(QStringLiteral("expires")).toInteger();
    const auto ids = claims.value(QStringLiteral("revoked"));
    if (claims.value(QStringLiteral("v")).toInt() != 1 || issued <= 0 || issued > now + 300
        || expires <= issued || expires - issued > 86400 || !ids.isArray())
        return {};

    static const QRegularExpression idPattern(QStringLiteral("\\A[0-9a-f]{32}\\z"));
    RevocationList result{issued, expires, {}};
    for (const auto id : ids.toArray()) {
        const QString value = id.toString();
        if (!idPattern.match(value).hasMatch())
            return {};
        result.ids.insert(value);
    }
    return result;
#endif
}

StatusUpdate verifyStatusUpdate(const QString &raw)
{
    StatusUpdate result;
    if (raw.size() > maxTokenLength) {
        result.error = QStringLiteral("The licence status code is too long.");
        return result;
    }
    const auto token = raw.simplified().remove(QLatin1Char(' '));
#ifndef Q_OS_WIN
    Q_UNUSED(token);
    result.error = QStringLiteral("Licence status verification requires Windows.");
#else
    const auto parts = token.split(QLatin1Char('.'));
    if (parts.size() != 3 || parts[0] != QLatin1String("PVOPSTATUS1")) {
        result.error = QStringLiteral("Paste a signed Phantom Optimiser licence status code.");
        return result;
    }
    QByteArray payload, signature;
    if (!decodeBase64Url(parts[1].toLatin1(), payload)
        || !decodeBase64Url(parts[2].toLatin1(), signature)
        || !verifySignature((parts[0] + QLatin1Char('.') + parts[1]).toLatin1(), signature)) {
        result.error = QStringLiteral("The licence status signature is invalid for this build.");
        return result;
    }
    const auto claims = QJsonDocument::fromJson(payload).object();
    const auto id = claims.value(QStringLiteral("id")).toString().toLower();
    const auto sequence = claims.value(QStringLiteral("seq")).toInteger();
    const auto paused = claims.value(QStringLiteral("paused"));
    static const QRegularExpression idPattern(QStringLiteral("\\A[0-9a-f]{32}\\z"));
    if (claims.value(QStringLiteral("v")).toInt() != 1 || !idPattern.match(id).hasMatch()
        || sequence <= 0 || !paused.isBool()) {
        result.error = QStringLiteral("The licence status code has invalid details.");
        return result;
    }
    result.valid = true;
    result.id = id;
    result.sequence = sequence;
    result.paused = paused.toBool();
#endif
    return result;
}

QString machineCode()
{
    QByteArray id = QSysInfo::machineUniqueId();
    if (id.isEmpty())
        id = QSysInfo::machineHostName().toUtf8();
    const auto digest = QCryptographicHash::hash(QByteArrayLiteral("PVOP-machine-v1:") + id,
                                                 QCryptographicHash::Sha256).toHex().toUpper();
    QStringList groups;
    for (int i = 0; i < 20; i += 5)
        groups << QString::fromLatin1(digest.mid(i, 5));
    return groups.join(QLatin1Char('-'));
}

Info verify(const QString &raw, qint64 nowSecs)
{
    Info info;
    QString token;
    for (const QChar c : raw) {
        if (!c.isSpace())
            token.append(c);
    }
    if (token.isEmpty() || token.size() > maxTokenLength) {
        info.error = QStringLiteral("Enter a valid licence key.");
        return info;
    }

#ifndef Q_OS_WIN
    info.error = QStringLiteral("Licence verification is only available on Windows.");
    return info;
#else
    const auto parts = token.split(QLatin1Char('.'));
    if (parts.size() != 3 || parts.at(0) != QLatin1String("PVOP1")) {
        info.error = QStringLiteral("This is not a Phantom Optimiser licence key.");
        return info;
    }

    QByteArray payload;
    QByteArray signature;
    if (!decodeBase64Url(parts.at(1).toLatin1(), payload)
        || !decodeBase64Url(parts.at(2).toLatin1(), signature)) {
        info.error = QStringLiteral("The licence key is damaged. Copy it again in full.");
        return info;
    }

    const QByteArray signedText = (parts.at(0) + QLatin1Char('.') + parts.at(1)).toLatin1();
    if (!verifySignature(signedText, signature)) {
        info.error = QStringLiteral("The licence key is not valid.");
        return info;
    }

    const auto claims = QJsonDocument::fromJson(payload).object();
    if (claims.value(QStringLiteral("v")).toInt() != 1
        || claims.value(QStringLiteral("id")).toString().isEmpty()) {
        info.error = QStringLiteral("This licence uses an unsupported format. Update the app.");
        return info;
    }

    const auto boundMachine = claims.value(QStringLiteral("machine")).toString();
    if (!boundMachine.isEmpty() && normalizedCode(boundMachine) != normalizedCode(machineCode())) {
        info.error = QStringLiteral("This licence was issued for a different PC.");
        return info;
    }

    const qint64 expires = qint64(claims.value(QStringLiteral("exp")).toDouble());
    if (expires > 0 && nowSecs >= expires) {
        info.error = QStringLiteral("This licence has expired.");
        return info;
    }

    info.id = claims.value(QStringLiteral("id")).toString();
    info.holder = claims.value(QStringLiteral("name")).toString().left(64);
    info.tier = claims.value(QStringLiteral("tier")).toString(QStringLiteral("Pro")).left(24);
    info.expiresAt = expires > 0 ? expires : 0;
    info.valid = true;
    return info;
#endif
}

} // namespace License
