#include "desktopwindows.h"

// Foreign X11 windows cannot be reparented on native Wayland, Cocoa or Windows.
DesktopWindows::DesktopWindows(QObject *parent) : QObject(parent) {}
DesktopWindows::~DesktopWindows() = default;
void DesktopWindows::setHostWindow(QWindow *) {}
QVariantMap DesktopWindows::list() const { return {{"windows", QVariantList{}}}; }
QString DesktopWindows::attach(const QString &) { return QStringLiteral("Требуется сеанс X11."); }
void DesktopWindows::detach() {}
bool DesktopWindows::eventFilter(QObject *watched, QEvent *event)
{
    return QObject::eventFilter(watched, event);
}
