#pragma once

#include <QElapsedTimer>
#include <QVariantList>
#include <QVariantMap>
#include <memory>

class HardwareMonitor
{
public:
    HardwareMonitor();
    ~HardwareMonitor();
    void sample();
    void track(quint32 pid);
    void stop();
    void reset();
    QVariantMap reading() const;
    QVariantList games() const;

private:
    struct State;
    std::unique_ptr<State> m_state;
};
