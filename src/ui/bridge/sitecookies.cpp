#include "sitecookies.h"

#include <QUrl>
#include <QtWebEngineCore/QWebEngineCookieStore>
#include <QtWebEngineQuick/QQuickWebEngineProfile>
#include <algorithm>

namespace {
bool matchesSite(const QNetworkCookie &cookie, const QUrl &url)
{
    if ((url.scheme() != "https" && url.scheme() != "http") || url.host().isEmpty())
        return false;
    const auto host = url.host(QUrl::FullyEncoded).toLower();
    const auto domain = cookie.domain().toLower();
    if (cookie.isSecure() && url.scheme() != "https")
        return false;
    return domain.startsWith('.')
        ? host == domain.mid(1) || host.endsWith(domain)
        : host == domain;
}
}

void SiteCookies::attach(QObject *profile)
{
    auto *web = qobject_cast<QQuickWebEngineProfile *>(profile);
    if (!web || cookies_.contains(profile))
        return;

    cookies_.insert(profile, {});
    auto *store = web->cookieStore();
    connect(profile, &QObject::destroyed, this, [this, profile] { cookies_.remove(profile); });
    connect(store, &QWebEngineCookieStore::cookieAdded, this, [this, profile](const QNetworkCookie &cookie) {
        auto found = cookies_.find(profile);
        if (found == cookies_.end())
            return;
        auto &list = *found;
        const auto existing = std::find_if(list.begin(), list.end(), [&cookie](const auto &entry) {
            return entry.hasSameIdentifier(cookie);
        });
        if (existing != list.end()) {
            if (existing->isSecure() != cookie.isSecure()) {
                existing->setSecure(cookie.isSecure());
                ++revision_;
                emit changed();
            }
            return;
        }
        auto identity = cookie;
        identity.setValue({});
        list.append(identity);
        ++revision_;
        emit changed();
    });
    connect(store, &QWebEngineCookieStore::cookieRemoved, this, [this, profile](const QNetworkCookie &cookie) {
        auto found = cookies_.find(profile);
        if (found == cookies_.end())
            return;
        const auto removed = found->removeIf([&cookie](const auto &entry) { return entry.hasSameIdentifier(cookie); });
        if (removed) {
            ++revision_;
            emit changed();
        }
    });
    store->loadAllCookies();
}

int SiteCookies::count(QObject *profile, const QUrl &url) const
{
    const auto found = cookies_.constFind(profile);
    if (found == cookies_.constEnd())
        return 0;
    return std::count_if(found->cbegin(), found->cend(), [&url](const auto &cookie) {
        return matchesSite(cookie, url);
    });
}

void SiteCookies::clearForSite(QObject *profile, const QUrl &url)
{
    auto *web = qobject_cast<QQuickWebEngineProfile *>(profile);
    const auto found = cookies_.constFind(profile);
    if (!web || found == cookies_.constEnd())
        return;
    const auto snapshot = *found;
    for (const auto &cookie : snapshot) {
        if (matchesSite(cookie, url))
            web->cookieStore()->deleteCookie(cookie, url);
    }
}
