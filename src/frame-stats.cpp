#include "frame-stats.h"

#include <QList>
#include <QtMath>
#include <algorithm>
#include <cmath>

namespace {
QList<QByteArray> csvFields(const QByteArray &line)
{
    QList<QByteArray> fields;
    QByteArray field;
    bool quoted = false;
    for (qsizetype i = 0; i < line.size(); ++i) {
        const char character = line[i];
        if (character == '"') {
            if (quoted && i + 1 < line.size() && line[i + 1] == '"') {
                field += '"';
                ++i;
            } else {
                quoted = !quoted;
            }
        } else if (character == ',' && !quoted) {
            fields.append(field.trimmed());
            field.clear();
        } else {
            field += character;
        }
    }
    if (quoted)
        return {};
    fields.append(field.trimmed());
    return fields;
}
}

void FrameStats::append(const QByteArray &chunk, quint32 pid)
{
    m_pending += chunk;
    qsizetype position = 0;
    while (true) {
        const auto end = m_pending.indexOf('\n', position);
        if (end < 0)
            break;
        const auto length = end - position;
        const auto line = length <= 16384 ? m_pending.mid(position, length) : QByteArray();
        position = end + 1;
        if (line.isEmpty())
            continue;
        const auto fields = csvFields(line);
        if (m_timeColumn < 0) {
            m_pidColumn = fields.indexOf("ProcessID");
            m_chainColumn = fields.indexOf("SwapChainAddress");
            m_timeColumn = fields.indexOf("DisplayedTime");
            if (m_pidColumn < 0 || m_chainColumn < 0)
                m_timeColumn = -1;
            continue;
        }

        if (fields.size() <= std::max({m_timeColumn, m_chainColumn, m_pidColumn})
            || fields[m_pidColumn].toUInt() != pid)
            continue;
        bool valid = false;
        const double duration = fields[m_timeColumn].toDouble(&valid);
        const auto &address = fields[m_chainColumn];
        if (!valid || !std::isfinite(duration) || duration <= 0 || address.isEmpty())
            continue;
        if (m_chains.size() >= 64 && !m_chains.contains(address))
            continue;
        auto &chain = m_chains[address];
        chain.milliseconds += duration;
        ++chain.frames;
    }
    m_pending.remove(0, position);
    if (m_pending.size() > 16384)
        m_pending.clear();
}

int FrameStats::averageFps() const
{
    const SwapChain *primary = nullptr;
    for (const auto &chain : m_chains) {
        if (!primary || chain.frames > primary->frames
            || (chain.frames == primary->frames && chain.milliseconds > primary->milliseconds))
            primary = &chain;
    }
    if (!primary || primary->frames < 2)
        return -1;
    const double fps = 1000.0 * double(primary->frames) / primary->milliseconds;
    return std::isfinite(fps) && fps <= 10000 ? qRound(fps) : -1;
}
