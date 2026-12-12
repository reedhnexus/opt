#include "optimizer.h"
#include "phantom-manager.h"

#include <cstring>

#include <QDir>
#include <QFile>
#include <QFont>
#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <QStandardPaths>
#include <QTextStream>
#include <cstdlib>

#ifdef Q_OS_WIN
#include <windows.h>
#endif

namespace {
QString g_log;

void collectMessages(QtMsgType, const QMessageLogContext &, const QString &message)
{
    if (g_log.size() < 12000)
        g_log += message + QLatin1Char('\n');
}
} // namespace

int main(int argc, char **argv)
{
#ifdef Q_OS_WIN
    if (argc == 2 && std::strcmp(argv[1], "--prepare-phantom-manager") == 0) {
        QCoreApplication app(argc, argv);
        return PhantomManager::prepare() ? EXIT_SUCCESS : EXIT_FAILURE;
    }
    if (argc == 2 && std::strcmp(argv[1], "--remove-phantom-manager") == 0) {
        QCoreApplication app(argc, argv);
        return PhantomManager::removeDownloaded() ? EXIT_SUCCESS : EXIT_FAILURE;
    }
#endif
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Purvansh Gaming"));
    // Retain the existing Qt settings and licence storage paths after the rebrand.
    app.setApplicationName(QStringLiteral("Purvansh Optimizer"));
    app.setApplicationDisplayName(QStringLiteral("Phantom Optimiser"));
    app.setApplicationVersion(QStringLiteral("1.4.6"));
    QFont font;
    font.setFamilies({QStringLiteral("Segoe UI Variable Display"), QStringLiteral("Segoe UI"),
                      QStringLiteral("Inter"), QStringLiteral("Noto Sans")});
    font.setPixelSize(14);
    app.setFont(font);
    QQuickStyle::setStyle(QStringLiteral("Basic"));
    qInstallMessageHandler(collectMessages);

    Optimizer backend;
    QQmlApplicationEngine engine;
    engine.setInitialProperties({{QStringLiteral("backend"), QVariant::fromValue(&backend)}});
    engine.loadFromModule(QStringLiteral("Purvansh.Optimizer"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty()) {
        const QString dir = QStandardPaths::writableLocation(QStandardPaths::AppLocalDataLocation);
        QDir().mkpath(dir);
        const QString logPath = dir + QStringLiteral("/startup-error.log");
        QFile file(logPath);
        if (file.open(QIODevice::WriteOnly | QIODevice::Truncate | QIODevice::Text))
            QTextStream(&file) << g_log;
#ifdef Q_OS_WIN
        const QString text = QStringLiteral("Phantom Optimiser could not start.\n\n")
                             + g_log.left(1600) + QStringLiteral("\n\nFull log: ") + logPath;
        MessageBoxW(nullptr, reinterpret_cast<LPCWSTR>(text.utf16()),
                    L"Phantom Optimiser", MB_OK | MB_ICONERROR);
#endif
        return EXIT_FAILURE;
    }
    return app.exec();
}
