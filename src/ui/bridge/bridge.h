#pragma once

#include "traffic.h"
#include "sitecookies.h"
#include "desktopwindows.h"

#include <QFutureWatcher>
#include <QLocalServer>
#include <QTimer>
#include <QObject>
#include <QProcess>
#include <QUrl>
#include <QVariantMap>

class WallforBridge final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool h264DecoderMissing READ h264DecoderMissing CONSTANT FINAL)
    Q_PROPERTY(QString initialUrl READ initialUrl CONSTANT FINAL)
    Q_PROPERTY(bool x11Host READ x11Host CONSTANT FINAL)
    Q_PROPERTY(DesktopWindows *embeddedWindows READ embeddedWindows CONSTANT FINAL)
    Q_PROPERTY(bool desktopWindowsAvailable READ desktopWindowsAvailable CONSTANT FINAL)
    Q_PROPERTY(SiteCookies *siteCookies READ siteCookies CONSTANT FINAL)
    Q_PROPERTY(TrafficMonitor *traffic READ traffic CONSTANT FINAL)
    Q_PROPERTY(QString isolatedProfileId READ isolatedProfileId CONSTANT FINAL)
    Q_PROPERTY(bool usesTorProxy READ usesTorProxy CONSTANT FINAL)
    Q_PROPERTY(QString torProxyAddress READ torProxyAddress CONSTANT FINAL)
    Q_PROPERTY(QString activeProxy READ activeProxy CONSTANT FINAL)
    Q_PROPERTY(QVariantMap audit READ audit NOTIFY auditChanged FINAL)
    Q_PROPERTY(bool auditing READ auditing NOTIFY auditingChanged FINAL)
    Q_PROPERTY(QString torStatus READ torStatus NOTIFY torStatusChanged FINAL)
    Q_PROPERTY(QString error READ error NOTIFY errorChanged FINAL)
    Q_PROPERTY(bool storageWritable READ storageWritable NOTIFY errorChanged FINAL)

    Q_PROPERTY(QString appearance READ appearance WRITE setAppearance NOTIFY appearanceChanged FINAL)
    Q_PROPERTY(bool animations READ animations WRITE setAnimations NOTIFY animationsChanged FINAL)
    Q_PROPERTY(bool modeChanging READ modeChanging NOTIFY modeChangingChanged FINAL)

public:
    WallforBridge(QString sessionPath, QVariantMap isolatedProfile, bool x11Host,
                  QProcessEnvironment launchEnvironment, QString launchProgram);
    static QVariantMap readProfile(const QString &sessionPath, const QString &id);
    static QString normalizeProxy(const QString &value);
    QString isolatedProfileId() const { return isolatedProfile_.value("id").toString(); }
    bool usesTorProxy() const { return true; }
    static QString torProxyAddress();
    QString activeProxy() const { return torProxyAddress(); }
    QString initialUrl() const { return initialUrl_; }
    void setInitialUrl(const QString &url) { initialUrl_ = url; }

    bool h264DecoderMissing() const;
    bool x11Host() const { return x11Host_; }
    DesktopWindows *embeddedWindows() { return &embeddedWindows_; }
    bool desktopWindowsAvailable() const {
#ifdef WALLFOR_HAS_X11
        return qEnvironmentVariableIsSet("DISPLAY");
#else
        return false;
#endif
    }
    SiteCookies *siteCookies() { return &siteCookies_; }
    TrafficMonitor *traffic() { return &traffic_; }
    QVariantMap audit() const { return audit_; }
    bool auditing() const { return watcher_.isRunning(); }
    QString torStatus() const { return torStatus_; }
    QString error() const { return error_; }
    bool storageWritable() const { return storageWritable_; }

    QString appearance() const { return appearance_; }
    void setAppearance(const QString &value);
    bool animations() const { return animations_; }
    void setAnimations(bool enabled);
    bool modeChanging() const { return modeServer_.isListening(); }
    Q_INVOKABLE QString openX11Host();
    Q_INVOKABLE QString openStandardMode();
    Q_INVOKABLE QVariantMap load();
    Q_INVOKABLE bool save(const QVariantMap &state);
    Q_INVOKABLE void refresh();
    Q_INVOKABLE QString navigate(const QString &input, const QString &searchEngine = QString()) const;
    Q_INVOKABLE void copyToClipboard(const QString &text) const;
    Q_INVOKABLE QString clipboardText() const;
    Q_INVOKABLE QString localPath(const QUrl &url) const { return url.toLocalFile(); }
    Q_INVOKABLE QString newId() const;
    Q_INVOKABLE QString origin(const QUrl &url) const;
    Q_INVOKABLE QString siteStorageScript(const QString &origin, const QString &token) const;
    Q_INVOKABLE QString credentialScript(const QString &token) const;
    Q_INVOKABLE QString host(const QUrl &url) const { return url.host(QUrl::EncodeUnicode); }
    Q_INVOKABLE QString discoverTor() const;
    Q_INVOKABLE QVariantMap checkProfileSettings(const QString &userAgent,
                                                  const QString &languages,
                                                  const QString &proxy) const;
    Q_INVOKABLE QString openProfile(const QString &id);
    Q_INVOKABLE QString prepareTorProxy(const QString &launcher);
    Q_INVOKABLE void launchTor(const QString &launcher);
    Q_INVOKABLE bool openDownloadFolder(const QString &directory) const;
    Q_INVOKABLE QString antiFingerprintScript() const;
    Q_INVOKABLE QString defaultDownloadDirectory() const;
    Q_INVOKABLE QUrl pathToUrl(const QString &path) const { return QUrl::fromLocalFile(path); }
    Q_INVOKABLE QVariantMap splitPath(const QString &filePath) const;
    Q_INVOKABLE QVariantMap torCircuitInfo() const;
    Q_INVOKABLE bool resetTorCircuit() const;
    Q_INVOKABLE void openExternalUrl(const QString &url);

signals:
    void externalUrlRequested(const QString &url);
    void auditChanged();
    void auditingChanged();
    void torStatusChanged();
    void errorChanged();
    void appearanceChanged();
    void animationsChanged();
    void modeChangingChanged();
    void modeSwitchReady();
    void modeSwitchFailed(const QString &message);

private:
    QString startMode(const QStringList &arguments);
    QString startTorLauncher(const QString &path);
    void setError(QString message);
    void setTorStatus(QString message);

    QString appearance_;
    bool animations_ = true;
    QString sessionPath_;
    QString initialUrl_;
    QVariantMap isolatedProfile_;
    QString error_;
    QString torStatus_;
    QVariantMap audit_;
    bool storageWritable_ = true;
    bool x11Host_ = false;
    DesktopWindows embeddedWindows_;
    QFutureWatcher<QVariantMap> watcher_;
    QProcessEnvironment launchEnvironment_;
    QString launchProgram_;
    QLocalServer modeServer_;
    QTimer modeDeadline_;
    TrafficMonitor traffic_;
    SiteCookies siteCookies_;
};
