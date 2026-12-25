#include "traffic.h"

#include <QDateTime>
#include <QHostAddress>
#include <QSet>
#include <QMutexLocker>
#include <QTimer>
#include <QUrl>
#include <QVariantMap>
#include <QtWebEngineCore/QWebEngineUrlRequestInfo>
#include <QtWebEngineCore/QWebEngineUrlRequestInterceptor>
#include <QtWebEngineQuick/QQuickWebEngineProfile>
#include <algorithm>

namespace {
constexpr int maximumEntries = 250;
constexpr int entryRole = Qt::UserRole + 1;

QVariantList requestHeaders(const QWebEngineUrlRequestInfo &request)
{
    static const QSet<QByteArray> visibleHeaders{
        "accept", "accept-encoding", "accept-language", "cache-control", "content-length",
        "content-type", "dnt", "sec-ch-ua", "sec-ch-ua-mobile", "sec-ch-ua-platform",
        "sec-fetch-dest", "sec-fetch-mode", "sec-fetch-site", "sec-fetch-user", "user-agent"
    };
    const auto headers = request.httpHeaders();
    auto names = headers.keys();
    std::sort(names.begin(), names.end());
    QVariantList snapshot;
    for (const auto &name : names) {
        if (snapshot.size() == 32)
            break;
        snapshot.append(QVariantMap{
            {"name", QString::fromLatin1(name.left(96))},
            {"value", visibleHeaders.contains(name.toLower())
                ? QString::fromLatin1(headers.value(name).left(320)) : QStringLiteral("Скрыто")}
        });
    }
    return snapshot;
}

class RequestObserver final : public QWebEngineUrlRequestInterceptor
{
public:
    RequestObserver(QQuickWebEngineProfile *profile, TrafficMonitor &monitor, QString name)
        : QWebEngineUrlRequestInterceptor(profile), monitor_(monitor), name_(std::move(name))
    {}

    void interceptRequest(QWebEngineUrlRequestInfo &request) override
    {
        if (!monitor_.recording())
            return;

        const auto url = request.requestUrl();
        const auto scheme = url.scheme();
        if (url.host().isEmpty() || (scheme != "http" && scheme != "https" && scheme != "ws" && scheme != "wss"))
            return;

        QUrl destination;
        destination.setScheme(scheme);
        destination.setHost(url.host());
        destination.setPort(url.port());
        QHostAddress literalAddress;
        literalAddress.setAddress(url.host());
        QString path = url.path(QUrl::FullyEncoded).left(512);
        if (path.isEmpty())
            path = "/";
        monitor_.add({
            destination.toString(QUrl::FullyEncoded),
            path,
            literalAddress.toString(),
            requestHeaders(request),
            name_,
            QString::fromLatin1(request.requestMethod()),
            QDateTime::currentDateTime().toString(QStringLiteral("HH:mm:ss")),
            request.resourceType() == QWebEngineUrlRequestInfo::ResourceTypeMainFrame
        });
    }

private:
    TrafficMonitor &monitor_;
    const QString name_;
};
}

TrafficMonitor::TrafficMonitor(QObject *parent) : QAbstractListModel(parent)
{
    auto *timer = new QTimer(this);
    connect(timer, &QTimer::timeout, this, &TrafficMonitor::publish);
    timer->start(300);
}

int TrafficMonitor::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : entries_.size();
}

QVariant TrafficMonitor::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || role != entryRole || index.row() >= entries_.size())
        return {};
    return entries_.at(index.row());
}

QHash<int, QByteArray> TrafficMonitor::roleNames() const
{
    return {{entryRole, "entry"}};
}

void TrafficMonitor::attach(QObject *profile, const QString &name)
{
    if (auto *webProfile = qobject_cast<QQuickWebEngineProfile *>(profile))
        webProfile->setUrlRequestInterceptor(new RequestObserver(webProfile, *this, name));
}

void TrafficMonitor::add(TrafficEntry entry)
{
    const QMutexLocker lock(&mutex_);
    if (!recording())
        return;
    if (pending_.size() == maximumEntries)
        pending_.pop_front();
    pending_.push_back(std::move(entry));
}

void TrafficMonitor::setRecording(bool enabled)
{
    if (recording_.exchange(enabled) == enabled)
        return;
    emit recordingChanged();
}

void TrafficMonitor::clear()
{
    {
        const QMutexLocker lock(&mutex_);
        pending_.clear();
    }
    if (!entries_.isEmpty()) {
        beginRemoveRows({}, 0, entries_.size() - 1);
        entries_.clear();
        endRemoveRows();
        emit entriesChanged();
    }
}

void TrafficMonitor::publish()
{
    std::deque<TrafficEntry> batch;
    {
        const QMutexLocker lock(&mutex_);
        batch.swap(pending_);
    }
    if (batch.empty())
        return;

    const int overflow = entries_.size() + static_cast<int>(batch.size()) - maximumEntries;
    if (overflow > 0) {
        beginRemoveRows({}, 0, overflow - 1);
        entries_.remove(0, overflow);
        endRemoveRows();
    }

    beginInsertRows({}, entries_.size(), entries_.size() + batch.size() - 1);
    for (const auto &entry : batch) {
        entries_.append(QVariantMap{
            {"destination", entry.destination}, {"path", entry.path}, {"ip", entry.literalIp},
            {"headers", entry.headers}, {"profile", entry.profile}, {"method", entry.method},
            {"time", entry.time}, {"navigation", entry.navigation}
        });
    }
    endInsertRows();
    emit entriesChanged();
}
