#pragma once

#include <QHash>
#include <QNetworkCookie>
#include <QObject>

class SiteCookies final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(uint revision READ revision NOTIFY changed FINAL)

public:
    using QObject::QObject;

    uint revision() const { return revision_; }
    Q_INVOKABLE void attach(QObject *profile);
    Q_INVOKABLE int count(QObject *profile, const QUrl &url) const;
    Q_INVOKABLE void clearForSite(QObject *profile, const QUrl &url);

signals:
    void changed();

private:
    QHash<QObject *, QList<QNetworkCookie>> cookies_;
    uint revision_ = 0;
};
