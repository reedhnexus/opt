#include "hardware-monitor.h"
#include "frame-stats.h"

#include <QCoreApplication>
#include <QCryptographicHash>
#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QProcess>
#include <QUuid>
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
#endif

struct HardwareMonitor::State {
    QVariantMap values;
#ifdef Q_OS_WIN
    HANDLE process = nullptr;
    DWORD pid = 0;
    QProcess fpsCapture;
    QString fpsSession;
    FrameStats frames;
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

QString gameName(HANDLE process)
{
    wchar_t image[32768]{};
    DWORD size = DWORD(std::size(image));
    if (!QueryFullProcessImageNameW(process, 0, image, &size))
        return {};
    const QString exe = QFileInfo(QString::fromWCharArray(image, int(size))).fileName().toLower();
    static const QHash<QString, QString> games{
        {"valorant-win64-shipping.exe", "VALORANT"},
        {"robloxplayerbeta.exe", "Roblox"}, {"robloxplayer.exe", "Roblox"},
        {"fortniteclient-win64-shipping.exe", "Fortnite"},
        {"cs2.exe", "Counter-Strike 2"},
        {"minecraft.windows.exe", "Minecraft for Windows"},
        {"r5apex.exe", "Apex Legends"}, {"r5apex_dx12.exe", "Apex Legends"},
        {"overwatch.exe", "Overwatch 2"},
        {"rocketleague.exe", "Rocket League"},
        {"league of legends.exe", "League of Legends"},
        {"dota2.exe", "Dota 2"},
        {"tslgame.exe", "PUBG: Battlegrounds"},
        {"rainbowsix.exe", "Rainbow Six Siege"}, {"rainbowsix_dx11.exe", "Rainbow Six Siege"},
        {"gta5.exe", "Grand Theft Auto V"}, {"gta5_enhanced.exe", "Grand Theft Auto V Enhanced"},
        {"rdr2.exe", "Red Dead Redemption 2"},
        {"eldenring.exe", "Elden Ring"}, {"cyberpunk2077.exe", "Cyberpunk 2077"},
        {"genshinimpact.exe", "Genshin Impact"}, {"yuanshen.exe", "Genshin Impact"},
        {"starrail.exe", "Honkai: Star Rail"},
        {"helldivers2.exe", "Helldivers 2"}, {"warframe.x64.exe", "Warframe"},
        {"deadbydaylight-win64-shipping.exe", "Dead by Daylight"}
    };
    return games.value(exe);
}

BOOL CALLBACK collectWindow(HWND window, LPARAM data)
{
    if (!IsWindowVisible(window) || GetWindow(window, GW_OWNER))
        return TRUE;
    DWORD pid = 0;
    GetWindowThreadProcessId(window, &pid);
    auto &inventory = *reinterpret_cast<WindowInventory *>(data);
    if (!pid || pid == GetCurrentProcessId() || inventory.seen.contains(pid))
        return TRUE;
    inventory.seen.insert(pid);
    const auto process = OpenProcess(PROCESS_QUERY_LIMITED_INFORMATION, FALSE, pid);
    if (!process)
        return TRUE;
    const auto name = gameName(process);
    CloseHandle(process);
    if (!name.isEmpty())
        inventory.windows.append(QVariantMap{{"pid", uint(pid)}, {"name", name}});
    return TRUE;
}

QString captureBinary()
{
    const auto path = QCoreApplication::applicationDirPath() + QStringLiteral("/PresentMon.exe");
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly) || file.size() != 421312)
        return {};
    QCryptographicHash hash(QCryptographicHash::Sha256);
    if (!hash.addData(&file)
        || hash.result().toHex() != "364e5d98d4d134bd54dd25c22ed2ca2f4883f8bc3ed6502bee0c151e3436d30c")
        return {};
    return path;
}

void hideConsole(QProcess &process)
{
    process.setCreateProcessArgumentsModifier([](QProcess::CreateProcessArguments *args) {
        args->flags |= CREATE_NO_WINDOW;
    });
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
    const auto game = gameName(process);
    if (game != window->toMap().value("name").toString()) {
        CloseHandle(process);
        m_state->values.insert("error", QStringLiteral("The game process changed. Refresh the game list."));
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
    state.values = {{"name", game}, {"running", true}, {"seconds", 0}};
    state.frames = {};
    const auto executable = captureBinary();
    if (executable.isEmpty()) {
        state.values.insert("fpsStatus", QStringLiteral("FPS capture component unavailable."));
        return;
    }
    state.fpsSession = QStringLiteral("Adrenaline-") + QUuid::createUuid().toString(QUuid::WithoutBraces);
    hideConsole(state.fpsCapture);
    state.fpsCapture.start(executable, {
        "--process_id", QString::number(pid), "--session_name", state.fpsSession,
        "--v2_metrics", "--output_stdout", "--no_console_stats", "--no_track_input",
        "--no_track_gpu", "--terminate_on_proc_exit"
    }, QIODevice::ReadOnly);
    state.values.insert("fpsStatus", QStringLiteral("Waiting for displayed frames."));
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
    if (state.fpsCapture.state() != QProcess::NotRunning) {
        if (state.fpsCapture.state() == QProcess::Starting)
            state.fpsCapture.waitForStarted(250);
        const auto executable = captureBinary();
        if (!executable.isEmpty() && !state.fpsSession.isEmpty()) {
            QProcess stopCapture;
            hideConsole(stopCapture);
            stopCapture.setProgram(executable);
            stopCapture.setArguments({"--session_name", state.fpsSession, "--terminate_existing_session"});
            stopCapture.startDetached();
        }
        if (!state.fpsCapture.waitForFinished(350)) {
            state.fpsCapture.kill();
            state.fpsCapture.waitForFinished(200);
        }
    }
    if (state.pid) {
        state.frames.append(state.fpsCapture.readAllStandardOutput(), state.pid);
        state.values.insert("averageFps", state.frames.averageFps());
    }
    state.fpsSession.clear();
    state.pid = 0;
    state.values.remove("fpsStatus");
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
    if (!state.fpsSession.isEmpty()) {
        state.frames.append(state.fpsCapture.readAllStandardOutput(), state.pid);
        state.fpsCapture.readAllStandardError();
        const int fps = state.frames.averageFps();
        state.values.insert("averageFps", fps);
        if (state.fpsCapture.state() == QProcess::NotRunning)
            state.values.insert("fpsStatus", QStringLiteral("FPS capture stopped or was blocked by Windows."));
        else if (fps >= 0)
            state.values.remove("fpsStatus");
    }
    state.values.insert("seconds", now / 1000);
    state.values.insert("cpu", usage);
    state.values.insert("gpu", gpu.game);
    state.values.insert("averageCpu", state.cpuCount ? qRound(double(state.cpuSum) / state.cpuCount) : -1);
    state.values.insert("averageGpu", state.gpuCount ? qRound(double(state.gpuSum) / state.gpuCount) : -1);
#endif
}
