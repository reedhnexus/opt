#include "hardware-monitor.h"

#include <QHash>
#include <QSet>
#include <iterator>
#include <vector>
#include <QThread>
#include <algorithm>
#include <cmath>

#ifdef Q_OS_WIN
#include <windows.h>
#include <pdh.h>
#include <pdhmsg.h>
#include <psapi.h>
#endif

struct HardwareMonitor::State {
    QVariantMap values;
#ifdef Q_OS_WIN
    HANDLE process = nullptr;
    DWORD pid = 0;
    PDH_HQUERY gpuQuery = nullptr;
    PDH_HCOUNTER gpuCounter = nullptr;
    bool gpuInitialized = false;
    QElapsedTimer elapsed;
    qint64 lastMs = 0;
    quint64 lastCpu = 0;
    qint64 cpuSum = 0, gpuSum = 0;
    int cpuCount = 0, gpuCount = 0;
#endif
};

HardwareMonitor::HardwareMonitor() : m_state(std::make_unique<State>()) {}
HardwareMonitor::~HardwareMonitor() { reset(); }

QVariantMap HardwareMonitor::reading() const { return m_state->values; }

#ifdef Q_OS_WIN
namespace {
quint64 processCpu(HANDLE process)
{
    FILETIME creation{}, exit{}, kernel{}, user{};
    if (!GetProcessTimes(process, &creation, &exit, &kernel, &user))
        return 0;
    return (quint64(kernel.dwHighDateTime) << 32 | kernel.dwLowDateTime)
        + (quint64(user.dwHighDateTime) << 32 | user.dwLowDateTime);
}

struct WindowInventory {
    QVariantList windows;
    QSet<DWORD> seen;
};

BOOL CALLBACK collectWindow(HWND window, LPARAM data)
{
    if (!IsWindowVisible(window) || GetWindow(window, GW_OWNER))
        return TRUE;
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    auto &inventory = *reinterpret_cast<WindowInventory *>(data);
    if (!pid || pid == GetCurrentProcessId() || inventory.seen.contains(pid))
        return TRUE;
    wchar_t title[512]{};
    const int length = GetWindowTextW(window, title, int(std::size(title)));
    if (length <= 0)
        return TRUE;
    inventory.seen.insert(pid);
    inventory.windows.append(QVariantMap{{"pid", uint(pid)},
                                         {"name", QString::fromWCharArray(title, length)}});
    return TRUE;
}

struct GpuReading {
    int system = -1;
    int game = -1;
};

GpuReading gpuReading(PDH_HQUERY query, PDH_HCOUNTER counter, DWORD pid)
{
    if (!query || PdhCollectQueryData(query) != ERROR_SUCCESS)
        return {};
    DWORD size = 0, count = 0;
    if (PdhGetFormattedCounterArrayW(counter, PDH_FMT_DOUBLE, &size, &count, nullptr) != PDH_MORE_DATA
        || !size || size > 16 * 1024 * 1024)
        return {};
    // Counter structures require pointer alignment.
    std::vector<PDH_FMT_COUNTERVALUE_ITEM_W> buffer(
        (size + sizeof(PDH_FMT_COUNTERVALUE_ITEM_W) - 1) / sizeof(PDH_FMT_COUNTERVALUE_ITEM_W));
    if (PdhGetFormattedCounterArrayW(counter, PDH_FMT_DOUBLE, &size, &count, buffer.data()) != ERROR_SUCCESS)
        return {};
    QHash<QString, double> allEngines, trackedEngines;
    for (DWORD i = 0; i < count; ++i) {
        const auto &entry = buffer[i];
        if (!entry.szName || (entry.FmtValue.CStatus != PDH_CSTATUS_VALID_DATA
                              && entry.FmtValue.CStatus != PDH_CSTATUS_NEW_DATA))
            continue;
        const double usage = entry.FmtValue.doubleValue;
        if (!std::isfinite(usage) || usage < 0)
            continue;
        const auto name = QString::fromWCharArray(entry.szName);
        const auto separator = name.indexOf(u'_', 4);
        bool validPid = false;
        const auto instancePid = separator > 4 ? name.mid(4, separator - 4).toUInt(&validPid) : 0;
        if (!name.startsWith(QStringLiteral("pid_")) || !validPid)
            continue;
        const auto engine = name.mid(separator + 1).section(u'#', 0, 0);
        allEngines[engine] += usage;
        if (pid && instancePid == pid)
            trackedEngines[engine] += usage;
    }
    auto busiest = [](const QHash<QString, double> &engines) {
        double usage = 0;
        for (const double value : engines)
            usage = std::max(usage, value);
        return qRound(std::clamp(usage, 0.0, 100.0));
    };
    if (allEngines.isEmpty())
        return {};
    return {busiest(allEngines), pid ? busiest(trackedEngines) : -1};
}
}
#endif

QVariantList HardwareMonitor::games() const
{
#ifdef Q_OS_WIN
    WindowInventory inventory;
    EnumWindows(collectWindow, reinterpret_cast<LPARAM>(&inventory));
    auto &windows = inventory.windows;
    std::sort(windows.begin(), windows.end(), [](const QVariant &a, const QVariant &b) {
        return a.toMap().value("name").toString().localeAwareCompare(b.toMap().value("name").toString()) < 0;
    });
    return windows;
#else
    return {};
#endif
}

void HardwareMonitor::track(quint32 pid)
{
#ifdef Q_OS_WIN
    const auto candidates = games();
    const auto window = std::find_if(candidates.cbegin(), candidates.cend(), [pid](const QVariant &candidate) {
        return candidate.toMap().value("pid").toUInt() == pid;
    });
    if (window == candidates.cend()) {
        m_state->values.insert("error", QStringLiteral("The window closed. Refresh the list and choose a game."));
        return;
    }
    auto process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION | SYNCHRONIZE, FALSE, pid);
    if (!process) {
        m_state->values.insert("error", QStringLiteral("Windows denied access to this process."));
        return;
    }
    stop();
    auto &state = *m_state;
    state.process = process;
    state.pid = pid;
    state.lastMs = 0;
    state.lastCpu = processCpu(process);
    state.cpuSum = state.gpuSum = 0;
    state.cpuCount = state.gpuCount = 0;
    state.elapsed.start();
    state.values = {{"name", window->toMap().value("name")}, {"running", true}, {"seconds", 0}};
#else
    Q_UNUSED(pid);
#endif
}

void HardwareMonitor::stop()
{
#ifdef Q_OS_WIN
    auto &state = *m_state;
    if (state.process) {
        CloseHandle(state.process);
        state.process = nullptr;
    }
    state.pid = 0;
    state.values.insert("running", false);
    state.values.remove("error");
#endif
}

void HardwareMonitor::reset()
{
    stop();
#ifdef Q_OS_WIN
    auto &state = *m_state;
    if (state.gpuQuery)
        PdhCloseQuery(state.gpuQuery);
    state.gpuQuery = nullptr;
    state.gpuCounter = nullptr;
    state.gpuInitialized = false;
#endif
    m_state->values.clear();
}

void HardwareMonitor::sample()
{
#ifdef Q_OS_WIN
    auto &state = *m_state;
    if (!state.gpuInitialized) {
        state.gpuInitialized = true;
        if (PdhOpenQueryW(nullptr, 0, &state.gpuQuery) == ERROR_SUCCESS
            && PdhAddEnglishCounterW(state.gpuQuery, L"\\GPU Engine(*)\\Utilization Percentage",
                                     0, &state.gpuCounter) != ERROR_SUCCESS) {
            PdhCloseQuery(state.gpuQuery);
            state.gpuQuery = nullptr;
        }
    }
    if (state.process && WaitForSingleObject(state.process, 0) != WAIT_TIMEOUT)
        stop();
    const auto gpu = gpuReading(state.gpuQuery, state.gpuCounter, state.pid);
    state.values.insert("systemGpu", gpu.system);
    if (!state.process)
        return;

    const auto now = state.elapsed.elapsed();
    const auto cpu = processCpu(state.process);
    int usage = -1;
    if (now > state.lastMs && cpu >= state.lastCpu) {
        const auto cores = std::max(1, QThread::idealThreadCount());
        usage = qRound(std::clamp(double(cpu - state.lastCpu) / ((now - state.lastMs) * 100.0 * cores),
                                  0.0, 100.0));
        state.cpuSum += usage;
        ++state.cpuCount;
    }
    state.lastMs = now;
    state.lastCpu = cpu;
    if (gpu.game >= 0) {
        state.gpuSum += gpu.game;
        ++state.gpuCount;
    }
    PROCESS_MEMORY_COUNTERS memory{};
    memory.cb = sizeof(memory);
    const qint64 memoryMiB = K32GetProcessMemoryInfo(state.process, &memory, sizeof(memory))
        ? qint64(memory.WorkingSetSize / (1024 * 1024)) : -1;
    state.values.insert("seconds", now / 1000);
    state.values.insert("cpu", usage);
    state.values.insert("gpu", gpu.game);
    state.values.insert("memoryMiB", memoryMiB);
    state.values.insert("averageCpu", state.cpuCount ? qRound(double(state.cpuSum) / state.cpuCount) : -1);
    state.values.insert("averageGpu", state.gpuCount ? qRound(double(state.gpuSum) / state.gpuCount) : -1);
#endif
}
