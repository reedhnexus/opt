#pragma once

#include <QByteArray>
#include <QHash>

class FrameStats
{
public:
    void append(const QByteArray &chunk, quint32 pid);
    int averageFps() const;

private:
    struct SwapChain { double milliseconds = 0; quint64 frames = 0; };
    QByteArray m_pending;
    QHash<QByteArray, SwapChain> m_chains;
    int m_pidColumn = -1, m_chainColumn = -1, m_timeColumn = -1;
};
