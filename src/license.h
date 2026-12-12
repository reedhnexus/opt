#pragma once

#include <QString>

namespace License {

struct Info {
    bool valid = false;
    QString id;
    QString holder;
    QString tier;
    qint64 expiresAt = 0; // seconds since epoch, 0 = never expires
    QString error;
};

struct StatusUpdate {
    bool valid = false;
    QString id;
    qint64 sequence = 0;
    bool paused = false;
    QString error;
};

StatusUpdate verifyStatusUpdate(const QString &token);

// Stable, non-reversible code for this PC. Customers send it to you so a key can be bound to their machine.
QString machineCode();

// Verifies the signature, machine binding and expiry of a licence key.
Info verify(const QString &token, qint64 nowSecs);

} // namespace License
