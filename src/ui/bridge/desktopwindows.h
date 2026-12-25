#pragma once

#include <QObject>
#include <QPointer>
#include <QRect>
#include <QTimer>
#include <QVariantMap>
#include <QWindow>

class DesktopWindows final : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QWindow *window READ window NOTIFY windowChanged FINAL)
    Q_PROPERTY(QString title READ title NOTIFY windowChanged FINAL)

public:
    explicit DesktopWindows(QObject *parent = nullptr);
    ~DesktopWindows() override;

    QWindow *window() const { return window_; }
    QString title() const { return title_; }
    void setHostWindow(QWindow *window);
    Q_INVOKABLE QVariantMap list() const;
    Q_INVOKABLE QString attach(const QString &id);
    Q_INVOKABLE void detach();

signals:
    void windowChanged();

private:
    bool eventFilter(QObject *watched, QEvent *event) override;

    QPointer<QWindow> host_;
    QPointer<QWindow> window_;
    QString title_;
    quint32 id_ = 0;
    quint32 root_ = 0;
    QRect originalGeometry_;
    QTimer monitor_;
};
