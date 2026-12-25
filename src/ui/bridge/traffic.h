#pragma once

#include <QAbstractListModel>
#include <QMutex>
#include <QVariantList>
#include <atomic>
#include <deque>

struct TrafficEntry {
    QString destination;
    QString path;
    QString literalIp;
    QVariantList headers;
    QString profile;
    QString method;
    QString time;
    bool navigation;
};

class TrafficMonitor final : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(bool recording READ recording WRITE setRecording NOTIFY recordingChanged FINAL)

public:
    explicit TrafficMonitor(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    bool recording() const { return recording_.load(); }
    void setRecording(bool enabled);

    Q_INVOKABLE void attach(QObject *profile, const QString &name);
    Q_INVOKABLE void clear();
    void add(TrafficEntry entry);

signals:
    void entriesChanged();
    void recordingChanged();

private:
    void publish();

    std::atomic_bool recording_{false};
    QMutex mutex_;
    std::deque<TrafficEntry> pending_;
    QVariantList entries_;
};
