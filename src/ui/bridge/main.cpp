#include "bridge.h"

#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QLibraryInfo>
#include <QLocalServer>
#include <QLocalSocket>
#include <QLockFile>
#include <QProcess>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlComponent>
#include <QQuickStyle>
#include <QQuickWindow>
#include <QRegularExpression>
#include <QStandardPaths>
#include <QTcpSocket>
#include <QTextStream>
#include <QThread>
#include <cstdio>
#ifdef Q_OS_LINUX
#include <dlfcn.h>
#include <unistd.h>
#endif
#include <QtWebEngineQuick/QtWebEngineQuick>
#include <QtWebEngineCore/qtwebenginecoreglobal.h>

namespace {
QString modeChannel(const QString &lockPath)
{
    const auto digest = QCryptographicHash::hash(QDir::cleanPath(lockPath).toUtf8(), QCryptographicHash::Sha256);
    return QStringLiteral("wallfor-mode-") + QString::fromLatin1(digest.toHex().first(32));
}

bool contactWindow(const QString &channel, const QString &url = QString())
{
    QLocalSocket socket;
    socket.connectToServer(channel);
    if (!socket.waitForConnected(1000))
        return false;
    if (!url.isEmpty()) {
        socket.write(url.toUtf8() + "\n");
        socket.flush();
    }
    return (socket.bytesAvailable() || socket.waitForReadyRead(1500)) && socket.readAll().startsWith("1");
}

bool configureLocalDevTools()
{
    const auto resource = QStringLiteral("/qtwebengine_devtools_resources.pak");
    const auto overridePath = qEnvironmentVariable("QTWEBENGINE_RESOURCES_PATH");
    if (!overridePath.isEmpty())
        return QFileInfo(overridePath + resource).isReadable();

    const auto systemPath = QLibraryInfo::path(QLibraryInfo::DataPath) + "/resources";
    if (QFileInfo(systemPath + resource).isReadable())
        return true;

    const auto localPath = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
        + "/wallfor/qtwebengine/" + QString::fromLatin1(qWebEngineVersion());
    if (!QFileInfo(localPath + resource).isReadable() ||
        !QFileInfo(localPath + "/qtwebengine_resources.pak").isReadable())
        return false;

    qputenv("QTWEBENGINE_RESOURCES_PATH", QFile::encodeName(localPath));
    return true;
}

QString ensureTorDaemonRunning()
{
    // 1. Probe port 9150 (Tor Browser)
    {
        QTcpSocket socket;
        socket.connectToHost(QStringLiteral("127.0.0.1"), 9150);
        if (socket.waitForConnected(120))
            return QStringLiteral("socks5://127.0.0.1:9150");
    }
    // 2. Probe port 9050 (system or daemon Tor)
    {
        QTcpSocket socket;
        socket.connectToHost(QStringLiteral("127.0.0.1"), 9050);
        if (socket.waitForConnected(120))
            return QStringLiteral("socks5://127.0.0.1:9050");
    }

#ifdef Q_OS_LINUX
    // 3. Start user Tor daemon in background
    const auto appData = QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/wallfor/tor");
    QDir().mkpath(appData);
    const auto torrcPath = appData + QStringLiteral("/torrc");
    QFile torrc(torrcPath);
    if (!torrc.exists()) {
        if (torrc.open(QIODevice::WriteOnly | QIODevice::Text)) {
            QTextStream out(&torrc);
            out << "SocksPort 127.0.0.1:9050\n";
            out << "DataDirectory " << appData << "\n";
            out << "RunAsDaemon 1\n";
            torrc.close();
        }
    }

    QString torBin = QStringLiteral("/usr/bin/tor");
    if (!QFileInfo(torBin).isExecutable())
        torBin = QStandardPaths::findExecutable(QStringLiteral("tor"));
    if (torBin.isEmpty() || !QFileInfo(torBin).isExecutable()) {
        const auto tbbTor = QDir::homePath() + QStringLiteral("/.local/share/tor-browser/Browser/TorBrowser/Tor/tor");
        if (QFileInfo(tbbTor).isExecutable())
            torBin = tbbTor;
    }

    if (!torBin.isEmpty() && QFileInfo(torBin).isExecutable()) {
        QProcess::startDetached(torBin, {QStringLiteral("-f"), torrcPath});
        for (int i = 0; i < 30; ++i) {
            QThread::msleep(150);
            QTcpSocket probe;
            probe.connectToHost(QStringLiteral("127.0.0.1"), 9050);
            if (probe.waitForConnected(100))
                return QStringLiteral("socks5://127.0.0.1:9050");
        }
    }

#endif
    // Keep the existing proxy requirement even when no local listener is running.
    return QStringLiteral("socks5://127.0.0.1:9050");
}
}

int main(int argc, char **argv)
{
#ifdef Q_OS_LINUX
    const auto mediaPath = QDir::homePath() + QStringLiteral("/.local/share/wallfor/media");
    if (QFileInfo(mediaPath + QStringLiteral("/libavcodec.so.62")).exists()) {
        const auto currentLd = QString::fromLocal8Bit(qgetenv("LD_LIBRARY_PATH"));
        if (!currentLd.startsWith(mediaPath) && !qEnvironmentVariableIsSet("WALLFOR_CODECS_LOADED")) {
            const auto newLd = mediaPath + (currentLd.isEmpty() ? "" : (":" + currentLd));
            qputenv("LD_LIBRARY_PATH", newLd.toLocal8Bit());
            qputenv("WALLFOR_CODECS_LOADED", "1");
            execv(argv[0], argv);
        }
    }
#endif
    QString readinessChannel;
    if (argc >= 3 && QByteArray(argv[argc - 2]) == "--mode-ready") {
        readinessChannel = QString::fromUtf8(argv[argc - 1]);
        static const QRegularExpression channelPattern(QStringLiteral(R"(\Awallfor-swap-[a-f0-9]{32}\z)"));
        if (!channelPattern.match(readinessChannel).hasMatch())
            return 1;
        argc -= 2;
        argv[argc] = nullptr;
    }
    const auto launchEnvironment = QProcessEnvironment::systemEnvironment();
    const auto invocationPath = QFile::decodeName(argv[0]);
    const auto invokedFile = QFileInfo(invocationPath);

    QCoreApplication::setApplicationName(QStringLiteral("Wallfor"));
    QCoreApplication::setOrganizationName(QStringLiteral("Wallfor"));
    const auto storage = QStandardPaths::writableLocation(QStandardPaths::AppDataLocation);
    auto sessionPath = storage + QStringLiteral("/session.json");
    auto lockPath = storage + QStringLiteral("/wallfor.lock");
    QVariantMap isolatedProfile;
    bool x11Host = false;
#ifdef WALLFOR_HAS_X11
    for (int i = 1; i < argc; ++i) {
        if (argv[i] && QByteArray(argv[i]) == "--x11-host") {
            x11Host = qEnvironmentVariableIsSet("DISPLAY");
        } else if (argv[i] && QByteArray(argv[i]) == "--no-x11-host") {
            x11Host = false;
            break;
        }
    }
    if (x11Host) {
        qputenv("QT_QPA_PLATFORM", "xcb");
    }

#endif
    QString targetUrl;
    for (int i = 1; i < argc; ++i) {
        if (argv[i] && argv[i][0] != '-') {
            const QString arg = QString::fromUtf8(argv[i]).trimmed();
            if (arg.contains(QStringLiteral("://")) || arg.endsWith(QStringLiteral(".html"))) {
                targetUrl = arg;
                break;
            }
        }
    }

    // Validate the embedded UI without activating a real session or starting services.
    if (argc == 2 && QByteArray(argv[1]) == "--check-ui") {
        QtWebEngineQuick::initialize();
        QGuiApplication checkApp(argc, argv);
        QQuickStyle::setStyle(QStringLiteral("Basic"));
        QQmlEngine checkEngine;
        QQmlComponent component(&checkEngine, QUrl(QStringLiteral("qrc:/Main.qml")),
                                QQmlComponent::PreferSynchronous);
        if (!component.isReady()) {
            qCritical().noquote() << component.errorString();
            return 1;
        }
        return 0;
    }
    if (x11Host) {
        lockPath = storage + QStringLiteral("/x11.lock");
        sessionPath = storage + QStringLiteral("/x11-session.json");
    }
    for (int i = 1; i < argc; ++i) {
        if (QByteArray(argv[i]) != "--chromium-profile")
            continue;
        if (++i >= argc || x11Host || !isolatedProfile.isEmpty())
            return 1;
        const QString id = QString::fromUtf8(argv[i]);
        static const QRegularExpression validId(QStringLiteral(R"(\A[A-Za-z0-9_-]{1,100}\z)"));
        if (!validId.match(id).hasMatch()) return 1;
        isolatedProfile = WallforBridge::readProfile(sessionPath, id);
        if (isolatedProfile.isEmpty()) return 1;
        const QString key = QString::fromLatin1(QCryptographicHash::hash(id.toUtf8(), QCryptographicHash::Sha256).toHex());
        sessionPath = storage + "/profile-" + key + ".json";
        lockPath = storage + "/profile-" + key + ".lock";
    }
    const auto torProxy = ensureTorDaemonRunning();
    qputenv("TZ", "UTC");

    auto flags = QByteArray("--proxy-server=") + torProxy.toLatin1()
        + " --proxy-bypass-list=<-loopback>"
        + " --disable-quic"
        + " --force-webrtc-ip-handling-policy=disable_non_proxied_udp"
        + " --disable-background-networking"
        + " --disable-component-update"
        + " --disable-domain-reliability"
        + " --no-pings"
        + " --disable-sync"
        + " --disable-speech-api"
        + " --disable-breakpad"
        + " --no-default-browser-check"
        + " --no-first-run"
        + " --autoplay-policy=no-user-gesture-required"
        + " --dns-prefetch-disable"
        + " --disable-speculative-connections"
        + " --disable-blink-features=AutomationControlled"
        + " --disable-features=MediaRouter,AutofillServerCommunication,OptimizationHints,Translate";
    qputenv("QTWEBENGINE_CHROMIUM_FLAGS", flags);

#ifdef Q_OS_LINUX
    if (QFileInfo(mediaPath + QStringLiteral("/libavcodec.so.62")).exists()) {
        dlopen(QFile::encodeName(mediaPath + "/libvvenc.so.1.13").constData(), RTLD_GLOBAL | RTLD_NOW);
        dlopen(QFile::encodeName(mediaPath + "/libx264.so.165").constData(), RTLD_GLOBAL | RTLD_NOW);
        dlopen(QFile::encodeName(mediaPath + "/libx265.so.215").constData(), RTLD_GLOBAL | RTLD_NOW);
        dlopen(QFile::encodeName(mediaPath + "/libavcodec.so.62").constData(), RTLD_GLOBAL | RTLD_NOW);
    }

#endif
    const bool localDevToolsAvailable = configureLocalDevTools();
    QtWebEngineQuick::initialize();
    QGuiApplication app(argc, argv);
    // Keep the installed path even if the package replaces the executable while Wallfor is running.
    const auto launchProgram = invokedFile.isExecutable() ? invokedFile.absoluteFilePath()
                                                         : QCoreApplication::applicationFilePath();
#ifdef Q_OS_LINUX
    app.setDesktopFileName(QStringLiteral("wallfor"));
#endif
    app.setWindowIcon(QIcon(QStringLiteral(":/brand/wallfor.png")));
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    if (!QDir().mkpath(storage)) {
        qCritical("Wallfor could not create the session directory.");
        return 1;
    }
    const auto activationChannel = modeChannel(lockPath);
    QLockFile lock(lockPath);
    lock.setStaleLockTime(0);
    if (!lock.tryLock()) {
        if (contactWindow(activationChannel, targetUrl)) {
            return readinessChannel.isEmpty() || contactWindow(readinessChannel) ? 0 : 1;
        }
        qCritical("Wallfor could not activate the existing window for this mode.");
        return 1;
    }

    WallforBridge bridge(sessionPath, isolatedProfile, x11Host, launchEnvironment, launchProgram);
    if (!targetUrl.isEmpty())
        bridge.setInitialUrl(targetUrl);
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("core"), &bridge);
    engine.rootContext()->setContextProperty(QStringLiteral("localDevToolsAvailable"), localDevToolsAvailable);
    engine.setOutputWarningsToStandardError(false);
    QObject::connect(&engine, &QQmlApplicationEngine::warnings, &engine, [](const QList<QQmlError> &warnings) {
        for (const auto &warning : warnings)
            std::fprintf(stderr, "%s\n", qPrintable(warning.toString()));
    });
    engine.load(QUrl(QStringLiteral("qrc:/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 1;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window)
        return 1;

    if (x11Host)
        bridge.embeddedWindows()->setHostWindow(window);

    QLocalServer activationServer;
    activationServer.setSocketOptions(QLocalServer::UserAccessOption);
    QLocalServer::removeServer(activationChannel);
    if (activationServer.listen(activationChannel)) {
        QObject::connect(&activationServer, &QLocalServer::newConnection, window, [&] {
            auto *socket = activationServer.nextPendingConnection();
            if (!socket)
                return;
            if (window->windowState() == Qt::WindowMinimized)
                window->showNormal();
            else
                window->show();
            window->raise();
            window->requestActivate();

            const auto processAndAck = [socket, &bridge] {
                const auto data = QString::fromUtf8(socket->readAll()).trimmed();
                if (!data.isEmpty() && (data.contains(QStringLiteral("://")) || data.endsWith(QStringLiteral(".html")))) {
                    bridge.openExternalUrl(data);
                }
                if (socket->state() == QLocalSocket::ConnectedState) {
                    socket->write("1\n");
                    socket->flush();
                    socket->disconnectFromServer();
                }
            };

            if (socket->bytesAvailable() > 0) {
                processAndAck();
            } else {
                QObject::connect(socket, &QLocalSocket::readyRead, window, processAndAck);
                QTimer::singleShot(400, socket, [socket, processAndAck] {
                    if (socket->state() == QLocalSocket::ConnectedState)
                        processAndAck();
                });
            }
            QObject::connect(socket, &QLocalSocket::disconnected, socket, &QObject::deleteLater);
        });
    }

    QTimer readinessDeadline;
    if (!readinessChannel.isEmpty()) {
        readinessDeadline.setSingleShot(true);
        QObject::connect(&readinessDeadline, &QTimer::timeout, &app, [&app] { app.exit(1); });
        readinessDeadline.start(11000);
        QObject::connect(window, &QQuickWindow::frameSwapped, &app, [&] {
            readinessDeadline.stop();
            if (!contactWindow(readinessChannel))
                app.exit(1);
        }, Qt::ConnectionType(Qt::QueuedConnection | Qt::SingleShotConnection));
        // A compositor can leave a newly opened window unexposed on another workspace.
        QTimer::singleShot(4500, window, [window] {
            if (window->isVisible())
                window->requestActivate();
        });
    }
    return app.exec();
}
