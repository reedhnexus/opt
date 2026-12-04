#include "optimizer.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQuickStyle>
#include <cstdlib>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    app.setOrganizationName(QStringLiteral("Purvansh Gaming"));
    app.setApplicationName(QStringLiteral("Purvansh Optimizer"));
    app.setApplicationVersion(QStringLiteral("1.0.0"));
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    Optimizer backend;
    QQmlApplicationEngine engine;
    engine.setInitialProperties({{QStringLiteral("backend"), QVariant::fromValue(&backend)}});
    engine.loadFromModule(QStringLiteral("Purvansh.Optimizer"), QStringLiteral("Main"));
    if (engine.rootObjects().isEmpty())
        return EXIT_FAILURE;
    return app.exec();
}
