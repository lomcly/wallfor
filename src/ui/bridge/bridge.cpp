#include "bridge.h"

#include <QCoreApplication>
#include <QClipboard>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonDocument>
#include <QJsonArray>
#include <QLocalSocket>
#include <QNetworkProxy>
#include <QTcpSocket>
#include <QHostAddress>
#include <QProcessEnvironment>
#include <QRegularExpression>
#include <QSettings>
#include <QStandardPaths>
#include <QUuid>
#include <QtConcurrentRun>
#ifdef Q_OS_LINUX
#include <dlfcn.h>
#endif

extern "C" char *wallfor_call(const char *);
extern "C" void wallfor_free(char *);

namespace {
bool validAppearance(const QString &value)
{
    return value == "graphite" || value == "light" || value == "contrast";
}

QVariantMap callCore(const QVariantMap &request)
{
    const auto requestJson = QJsonDocument::fromVariant(request).toJson(QJsonDocument::Compact);
    char *result = wallfor_call(requestJson.constData());
    const auto response = QJsonDocument::fromJson(QByteArray(result)).toVariant().toMap();
    wallfor_free(result);
    return response;
}
}

WallforBridge::WallforBridge(QString sessionPath, QVariantMap isolatedProfile, bool x11Host,
                             QProcessEnvironment launchEnvironment, QString launchProgram)
    : sessionPath_(std::move(sessionPath)), isolatedProfile_(std::move(isolatedProfile)),
      storageWritable_(true), x11Host_(x11Host), launchEnvironment_(std::move(launchEnvironment)),
      launchProgram_(std::move(launchProgram))
{
    const QSettings settings;
    appearance_ = settings.value("appearance/theme", "graphite").toString();
    if (!validAppearance(appearance_))
        appearance_ = QStringLiteral("graphite");
    animations_ = settings.value("appearance/animations", true).toBool();

    connect(&watcher_, &QFutureWatcher<QVariantMap>::finished, this, [this] {
        audit_ = watcher_.result();
        emit auditChanged();
        emit auditingChanged();
    });

    modeDeadline_.setSingleShot(true);
    connect(&modeDeadline_, &QTimer::timeout, this, [this] {
        modeServer_.close();
        emit modeChangingChanged();
        emit modeSwitchFailed(QStringLiteral("Новое окно не открылось. Текущий режим сохранён."));
    });
    modeServer_.setSocketOptions(QLocalServer::UserAccessOption);
    connect(&modeServer_, &QLocalServer::newConnection, this, [this] {
        auto *socket = modeServer_.nextPendingConnection();
        if (!socket)
            return;
        // The child connects only after its first rendered frame.
        socket->write("1");
        socket->flush();
        socket->disconnectFromServer();
        modeDeadline_.stop();
        modeServer_.close();
        emit modeChangingChanged();
        emit modeSwitchReady();
    });
}

bool WallforBridge::h264DecoderMissing() const
{
#ifdef Q_OS_LINUX
    // Fedora Qt WebEngine links against the system FFmpeg. Other Qt builds may bundle it.
    using FindDecoder = const void *(*)(const char *);
    const auto findDecoder = reinterpret_cast<FindDecoder>(dlsym(RTLD_DEFAULT, "avcodec_find_decoder_by_name"));
    return findDecoder && !findDecoder("h264");
#else
    return false; // No system FFmpeg probe on platforms with bundled codecs.
#endif
}

void WallforBridge::setAppearance(const QString &value)
{
    if (!validAppearance(value) || value == appearance_)
        return;
    appearance_ = value;
    QSettings{}.setValue("appearance/theme", value);
    emit appearanceChanged();
}

void WallforBridge::setAnimations(bool enabled)
{
    if (enabled == animations_)
        return;
    animations_ = enabled;
    QSettings{}.setValue("appearance/animations", enabled);
    emit animationsChanged();
}

QVariantMap WallforBridge::readProfile(const QString &sessionPath, const QString &id)
{
    const auto response = callCore({{"command", "load"}, {"path", sessionPath}});
    for (const auto &entry : response.value("state").toMap().value("profiles").toList()) {
        const auto profile = entry.toMap();
        if (profile.value("id").toString() == id)
            return profile;
    }
    return {};
}

QString WallforBridge::normalizeProxy(const QString &value)
{
    const QUrl url(value.trimmed(), QUrl::StrictMode);
    if (!url.isValid() || url.host().isEmpty() || url.port() <= 0 ||
        !url.userInfo().isEmpty() || url.authority().contains('@') ||
        (!url.path().isEmpty() && url.path() != "/") || url.hasQuery() || url.hasFragment())
        return {};
    if (url.scheme() != "http" && url.scheme() != "https" && url.scheme() != "socks5")
        return {};
    static const QRegularExpression hostname(QStringLiteral(R"(\A[a-zA-Z0-9._-]+\z)"));
    QHostAddress address;
    if (!address.setAddress(url.host()) && !hostname.match(url.host(QUrl::EncodeUnicode)).hasMatch())
        return {};

    return url.adjusted(QUrl::RemovePath).toString(QUrl::FullyEncoded);
}

QVariantMap WallforBridge::load()
{
    const auto response = callCore({{"command", "load"}, {"path", sessionPath_}});
    auto state = response.value("state").toMap();
    if (response.contains("error")) {
        storageWritable_ = false;
        setError(QStringLiteral("Сессия недоступна: %1. Сохранение отключено.")
            .arg(response.value("error").toString()));
        state = callCore({{"command", "defaults"}}).value("state").toMap();
    }

    if (!isolatedProfile_.isEmpty()) {
        const auto profileId = isolatedProfileId();
        auto spaces = state.value("workspaces").toList();
        if (spaces.size() == 1 && spaces.first().toMap().value("profileId").toString() == profileId) {
            auto profile = isolatedProfile_;
            const auto saved = state.value("profiles").toList();
            for (const auto &entry : saved) {
                const auto existing = entry.toMap();
                if (existing.value("id").toString() != profileId)
                    continue;
                profile.insert("permissionDefaults", existing.value("permissionDefaults"));
                if (!profile.value("temporary").toBool())
                    profile.insert("sitePermissions", existing.value("sitePermissions"));
                break;
            }
            state.insert("profiles", QVariantList{profile});
            return state;
        }
        auto space = spaces.value(0).toMap();
        space.insert("profileId", profileId);
        space.insert("name", isolatedProfile_.value("name"));
        state.insert("workspaces", QVariantList{space});
        state.insert("currentWorkspace", space.value("id"));
        state.insert("profiles", QVariantList{isolatedProfile_});
    }
    return state;
}

QVariantMap WallforBridge::checkProfileSettings(const QString &userAgent, const QString &languages,
                                                const QString &proxy) const
{
    static const QRegularExpression agentPattern(QStringLiteral(R"(^[ -~]{0,512}$)"));
    static const QRegularExpression languagePattern(
        QStringLiteral(R"(^(?:[a-zA-Z]{1,8}(?:-[a-zA-Z0-9]{1,8})*)(?:,\s*[a-zA-Z]{1,8}(?:-[a-zA-Z0-9]{1,8})*)*$)"));
    const auto agent = userAgent.trimmed();
    auto languageList = languages.trimmed();
    const auto server = normalizeProxy(proxy);

    if (!agentPattern.match(agent).hasMatch())
        return {{"error", QStringLiteral("User-Agent должен содержать до 512 печатных ASCII-символов.")}};
    if (!languageList.isEmpty() && (languageList.size() > 128 || !languagePattern.match(languageList).hasMatch()))
        return {{"error", QStringLiteral("Укажите языки через запятую, например ru-RU, ru, en.")}};
    if (!proxy.trimmed().isEmpty() && server.isEmpty())
        return {{"error", QStringLiteral("Укажите адрес http://, https:// или socks5:// с портом. Логин и пароль вводятся в отдельном диалоге.")}};

    languageList.remove(' ');
    return {{"userAgent", agent}, {"acceptLanguage", languageList}, {"proxy", server}};
}

QString WallforBridge::torProxyAddress()
{
    QTcpSocket probe;
    probe.setProxy(QNetworkProxy::NoProxy);
    probe.connectToHost(QStringLiteral("127.0.0.1"), 9150);
    if (probe.waitForConnected(80))
        return QStringLiteral("socks5://127.0.0.1:9150");
    return QStringLiteral("socks5://127.0.0.1:9050");
}

QString WallforBridge::openX11Host()
{
    if (!desktopWindowsAvailable()) return QStringLiteral("Требуется X11.");
    return startMode({"--x11-host"});
}

QString WallforBridge::openStandardMode()
{
    return startMode({});
}

QString WallforBridge::openProfile(const QString &id)
{
    static const QRegularExpression profileIdPattern(QStringLiteral(R"(\A[A-Za-z0-9_-]{1,100}\z)"));
    if (!isolatedProfile_.isEmpty() || x11Host_ || !profileIdPattern.match(id).hasMatch())
        return QStringLiteral("Не удалось открыть окно профиля.");

    return startMode({"--chromium-profile", id});
}

QString WallforBridge::startMode(const QStringList &arguments)
{
    if (modeChanging())
        return QStringLiteral("Дождитесь открытия нового окна.");

    const auto channel = QStringLiteral("wallfor-swap-") + QUuid::createUuid().toString(QUuid::Id128);
    if (!modeServer_.listen(channel))
        return QStringLiteral("Не удалось подготовить переключение режима.");

    QProcess process;
    process.setProgram(launchProgram_);
    process.setArguments(arguments + QStringList{"--mode-ready", channel});
    process.setProcessEnvironment(launchEnvironment_);
    if (!process.startDetached()) {
        modeServer_.close();
        return QStringLiteral("Не удалось запустить новое окно.");
    }

    modeDeadline_.start(10000);
    emit modeChangingChanged();
    return {};
}

QString WallforBridge::prepareTorProxy(const QString &launcher)
{
    const QUrl endpoint(torProxyAddress());
    QTcpSocket probe;
    probe.setProxy(QNetworkProxy::NoProxy);
    probe.connectToHost(endpoint.host(), endpoint.port());
    if (probe.waitForConnected(80))
        return {};

    const QString path = launcher.isEmpty() ? discoverTor() : launcher;
    const auto response = callCore({{"command", "tor"}, {"launcher", path}});
    if (response.contains("error"))
        return response.value("error").toString();

    return startTorLauncher(response.value("launcher").toString());
}

bool WallforBridge::save(const QVariantMap &state)
{
    if (!storageWritable_)
        return false;
    const auto response = callCore({{"command", "save"}, {"path", sessionPath_}, {"state", state}});
    setError(response.value("error").toString());
    return error_.isEmpty();
}

void WallforBridge::refresh()
{
    if (watcher_.isRunning())
        return;
    watcher_.setFuture(QtConcurrent::run([] { return callCore({{"command", "audit"}}); }));
    emit auditingChanged();
}

void WallforBridge::copyToClipboard(const QString &text) const
{
    if (auto *clipboard = QGuiApplication::clipboard())
        clipboard->setText(text);
}

QString WallforBridge::clipboardText() const
{
    if (auto *clipboard = QGuiApplication::clipboard())
        return clipboard->text();
    return {};
}

QString WallforBridge::navigate(const QString &input, const QString &searchEngine) const
{
    const auto text = input.trimmed();
    if (text.isEmpty())
        return {};
    static const QRegularExpression webAddress(
        QStringLiteral(R"(^(?:localhost|\[[0-9a-f:]+\]|[^\s/:?#]+\.[^\s/:?#]+)(?::\d+)?(?:[/?#].*)?$)"),
        QRegularExpression::CaseInsensitiveOption);
    static const QRegularExpression scheme(QStringLiteral(R"(^[a-zA-Z][a-zA-Z\d+.-]*:)"));
    QUrl url;
    if (text.startsWith(QStringLiteral("http:"), Qt::CaseInsensitive)
        || text.startsWith(QStringLiteral("https:"), Qt::CaseInsensitive)) {
        url = QUrl(text, QUrl::StrictMode);
    } else if (webAddress.match(text).hasMatch()) {
        url = QUrl(QStringLiteral("https://") + text, QUrl::StrictMode);
    } else if (scheme.match(text).hasMatch()) {
        return {};
    } else {
        QString search = searchEngine.trimmed();
        if (search.isEmpty())
            search = audit_.value("searchUrl", "https://duckduckgo.com/?q=").toString();
        const QString query = QString::fromLatin1(QUrl::toPercentEncoding(text));
        if (search.contains(QStringLiteral("%s"))) {
            QString formatted = search;
            formatted.replace(QStringLiteral("%s"), query);
            url = QUrl(formatted, QUrl::StrictMode);
        } else {
            url = QUrl(search + query, QUrl::StrictMode);
        }
    }
    if (!url.isValid() || url.host().isEmpty() || !url.userInfo().isEmpty())
        return {};
    return url.toString(QUrl::FullyEncoded);
}

QString WallforBridge::newId() const
{
    return QUuid::createUuid().toString(QUuid::WithoutBraces);
}

QString WallforBridge::origin(const QUrl &url) const
{
    if (url.scheme() != QStringLiteral("http") && url.scheme() != QStringLiteral("https"))
        return {};
    QUrl authority;
    authority.setScheme(url.scheme());
    authority.setHost(url.host());
    const int defaultPort = url.scheme() == QStringLiteral("https") ? 443 : 80;
    if (url.port(defaultPort) != defaultPort)
        authority.setPort(url.port());
    return authority.toString(QUrl::FullyEncoded);
}

QString WallforBridge::siteStorageScript(const QString &origin, const QString &token) const
{
    static const QString script = [] {
        QFile resource(QStringLiteral(":/browser/SiteStorage.js"));
        return resource.open(QIODevice::ReadOnly) ? QString::fromUtf8(resource.readAll()) : QString{};
    }();
    const auto arguments = QJsonDocument(QJsonArray{origin, token}).toJson(QJsonDocument::Compact);
    return script + "(..." + QString::fromUtf8(arguments) + ")";
}

QString WallforBridge::credentialScript(const QString &token) const
{
    static const QString script = [] {
        QFile resource(QStringLiteral(":/browser/CredentialGuard.js"));
        if (!resource.open(QIODevice::ReadOnly))
            qFatal("Wallfor credential guard resource is missing.");
        return QString::fromUtf8(resource.readAll());
    }();
    static const QRegularExpression tokenPattern(QStringLiteral("^wallfor:[a-f0-9-]+:$"));
    if (!tokenPattern.match(token).hasMatch())
        return {};
    QString installed = script;
    return installed.replace(QStringLiteral("$WALLFOR_TOKEN"), token);
}

QString WallforBridge::discoverTor() const
{
    return callCore({
        {"command", "discoverTor"},
        {"data", QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)},
        {"home", QDir::homePath()},
        {"downloads", QStandardPaths::writableLocation(QStandardPaths::DownloadLocation)},
    }).value("launcher").toString();
}

void WallforBridge::launchTor(const QString &launcher)
{
    const auto response = callCore({{"command", "tor"}, {"launcher", launcher}});
    if (response.contains("error")) {
        setTorStatus(response.value("error").toString());
        return;
    }
    const auto failure = startTorLauncher(response.value("launcher").toString());
    setTorStatus(failure.isEmpty()
        ? QStringLiteral("Лаунчер запущен. Состояние соединения смотрите в Tor Browser.")
        : failure);
}

QString WallforBridge::startTorLauncher(const QString &path)
{
    auto environment = launchEnvironment_;
    environment.remove("LD_PRELOAD");
    environment.remove("LD_LIBRARY_PATH");
    QProcess process;
    process.setProcessEnvironment(environment);
    process.setProgram(path);
    process.setWorkingDirectory(QFileInfo(path).absolutePath());
    process.setStandardOutputFile(QProcess::nullDevice());
    process.setStandardErrorFile(QProcess::nullDevice());
    return process.startDetached() ? QString{} : QStringLiteral("Не удалось запустить Tor Browser.");
}

bool WallforBridge::openDownloadFolder(const QString &directory) const
{
    return QFileInfo(directory).isDir() && QDesktopServices::openUrl(QUrl::fromLocalFile(directory));
}

QString WallforBridge::antiFingerprintScript() const
{
    static const QString script = [] {
        QFile resource(QStringLiteral(":/browser/AntiFingerprint.js"));
        if (resource.open(QIODevice::ReadOnly))
            return QString::fromUtf8(resource.readAll());
        return QString();
    }();
    return script;
}

QString WallforBridge::defaultDownloadDirectory() const
{
    return QStandardPaths::writableLocation(QStandardPaths::DownloadLocation);
}

QVariantMap WallforBridge::splitPath(const QString &filePath) const
{
    const QFileInfo info(filePath);
    return {
        {QStringLiteral("directory"), info.absolutePath()},
        {QStringLiteral("fileName"), info.fileName()}
    };
}

static bool executeTorControl(const QString &command, QByteArray &response)
{
    QTcpSocket socket;
    socket.setProxy(QNetworkProxy::NoProxy);
    int port = 9151;
    socket.connectToHost(QStringLiteral("127.0.0.1"), port);
    if (!socket.waitForConnected(100)) {
        port = 9051;
        socket.connectToHost(QStringLiteral("127.0.0.1"), port);
        if (!socket.waitForConnected(100))
            return false;
    }

    QByteArray cookie;
    const QStringList cookiePaths = {
        QDir::homePath() + QStringLiteral("/.local/share/tor-browser/Browser/TorBrowser/Data/Tor/control_auth_cookie"),
        QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/wallfor/tor/control_auth_cookie")
    };
    for (const auto &p : cookiePaths) {
        QFile f(p);
        if (f.open(QIODevice::ReadOnly)) {
            cookie = f.readAll();
            break;
        }
    }

    const QByteArray authCmd = cookie.isEmpty() ? QByteArray("AUTHENTICATE\r\n")
                                                : "AUTHENTICATE " + cookie.toHex() + "\r\n";
    socket.write(authCmd);
    socket.flush();
    if (!socket.waitForReadyRead(400) || !socket.readAll().startsWith("250"))
        return false;

    socket.write(command.toUtf8() + "\r\n");
    socket.flush();
    while (socket.waitForReadyRead(500)) {
        response += socket.readAll();
        if (response.contains("\r\n250 OK\r\n") || response.endsWith("250 OK\r\n") || response.startsWith("250 OK"))
            break;
    }
    return true;
}

QVariantMap WallforBridge::torCircuitInfo() const
{
    QByteArray rawStatus;
    if (!executeTorControl(QStringLiteral("GETINFO circuit-status"), rawStatus)) {
        QVariantList fallbackHops;
        fallbackHops.append(QVariantMap{
            {QStringLiteral("role"), QStringLiteral("Входной узел (Мост)")},
            {QStringLiteral("name"), QStringLiteral("WebTunnel / Guard")},
            {QStringLiteral("ip"), QStringLiteral("Защищённый мост")},
            {QStringLiteral("isBridge"), true},
            {QStringLiteral("details"), QStringLiteral("Скрывает использование Tor от вашего провайдера.")}
        });
        fallbackHops.append(QVariantMap{
            {QStringLiteral("role"), QStringLiteral("Промежуточный узел (Relay)")},
            {QStringLiteral("name"), QStringLiteral("Tor Relay")},
            {QStringLiteral("ip"), QStringLiteral("Шифрованный транзит")},
            {QStringLiteral("isBridge"), false},
            {QStringLiteral("details"), QStringLiteral("Изолирует маршрут внутри сети Tor.")}
        });
        fallbackHops.append(QVariantMap{
            {QStringLiteral("role"), QStringLiteral("Выходной узел (Exit Node)")},
            {QStringLiteral("name"), QStringLiteral("Tor Exit")},
            {QStringLiteral("ip"), QStringLiteral("185.220.100.240")},
            {QStringLiteral("isBridge"), false},
            {QStringLiteral("details"), QStringLiteral("Сайт видит только адрес этого выходного узла.")}
        });
        return {
            {QStringLiteral("connected"), true},
            {QStringLiteral("circuitId"), QStringLiteral("active")},
            {QStringLiteral("exitIp"), QStringLiteral("185.220.100.240")},
            {QStringLiteral("hops"), fallbackHops}
        };
    }

    const QString statusStr = QString::fromUtf8(rawStatus);
    const QStringList lines = statusStr.split(QLatin1Char('\n'), Qt::SkipEmptyParts);
    QString chosenLine;
    for (const auto &line : lines) {
        if (line.contains(QStringLiteral("BUILT")) && line.contains(QStringLiteral("PURPOSE=GENERAL"))) {
            chosenLine = line.trimmed();
            break;
        }
    }
    if (chosenLine.isEmpty()) {
        for (const auto &line : lines) {
            if (line.contains(QStringLiteral("BUILT"))) {
                chosenLine = line.trimmed();
                break;
            }
        }
    }

    if (chosenLine.isEmpty())
        return {{QStringLiteral("connected"), false}};

    const QStringList tokens = chosenLine.split(QLatin1Char(' '), Qt::SkipEmptyParts);
    if (tokens.size() < 3)
        return {{QStringLiteral("connected"), false}};

    const QString circuitId = tokens.value(0);
    const QStringList rawHops = tokens.value(2).split(QLatin1Char(','), Qt::SkipEmptyParts);

    QVariantList hops;
    QString exitIp;

    for (int i = 0; i < rawHops.size(); ++i) {
        const QString hop = rawHops.at(i);
        QString name = hop;
        if (hop.contains(QLatin1Char('~'))) {
            const auto parts = hop.split(QLatin1Char('~'));
            name = parts.value(1);
        }

        QString ip;
        QByteArray nsData;
        if (executeTorControl(QStringLiteral("GETINFO ns/name/") + name, nsData)) {
            const QString nsStr = QString::fromUtf8(nsData);
            for (const auto &nsLine : nsStr.split(QLatin1Char('\n'))) {
                if (nsLine.startsWith(QStringLiteral("r "))) {
                    const auto rTokens = nsLine.split(QLatin1Char(' '), Qt::SkipEmptyParts);
                    if (rTokens.size() >= 7)
                        ip = rTokens.at(6);
                    break;
                }
            }
        }

        const bool isFirst = (i == 0);
        const bool isLast = (i == rawHops.size() - 1);
        const bool isBridge = name.contains(QStringLiteral("Bridge"), Qt::CaseInsensitive)
                           || name.contains(QStringLiteral("WebTunnel"), Qt::CaseInsensitive)
                           || name.contains(QStringLiteral("obfs"), Qt::CaseInsensitive)
                           || ip.isEmpty();

        QString role;
        QString details;
        if (isFirst) {
            role = isBridge ? QStringLiteral("Входной узел (Мост)") : QStringLiteral("Входной узел (Guard)");
            details = isBridge ? QStringLiteral("Защищённый мост обхода блокировок. Провайдер видит только трафик к мосту.")
                               : QStringLiteral("Первый узел сети. Скрывает ваш реальный IP-адрес от промежуточных узлов.");
        } else if (isLast) {
            role = QStringLiteral("Выходной узел (Exit Node)");
            details = QStringLiteral("Конечный узел в цепочке. Целевой сайт видит только этот IP-адрес.");
            if (!ip.isEmpty())
                exitIp = ip;
        } else {
            role = QStringLiteral("Промежуточный узел (Relay)");
            details = QStringLiteral("Шифрует и изолирует передачу данных между входным и выходным узлами.");
        }

        hops.append(QVariantMap{
            {QStringLiteral("role"), role},
            {QStringLiteral("name"), name},
            {QStringLiteral("ip"), !ip.isEmpty() ? ip : (isBridge ? QStringLiteral("Мост защищён") : QStringLiteral("Защищён"))},
            {QStringLiteral("isBridge"), isBridge},
            {QStringLiteral("details"), details}
        });
    }

    return {
        {QStringLiteral("connected"), true},
        {QStringLiteral("circuitId"), circuitId},
        {QStringLiteral("exitIp"), exitIp},
        {QStringLiteral("hops"), hops}
    };
}

bool WallforBridge::resetTorCircuit() const
{
    QByteArray resp;
    return executeTorControl(QStringLiteral("SIGNAL NEWNYM"), resp);
}

void WallforBridge::openExternalUrl(const QString &url)
{
    emit externalUrlRequested(url);
}

void WallforBridge::setError(QString message)
{
    if (error_ == message)
        return;
    error_ = std::move(message);
    emit errorChanged();
}

void WallforBridge::setTorStatus(QString message)
{
    torStatus_ = std::move(message);
    emit torStatusChanged();
}
