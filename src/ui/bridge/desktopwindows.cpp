#include "desktopwindows.h"

#include <QEvent>
#include <QGuiApplication>
#include <QtGui/qguiapplication_platform.h>
#include <QStringList>
#include <xcb/xcb.h>
#include <cstdlib>
#include <memory>

namespace {
template<typename T>
using Reply = std::unique_ptr<T, decltype(&std::free)>;

xcb_connection_t *connection()
{
    auto *platform = qGuiApp->nativeInterface<QNativeInterface::QX11Application>();
    return platform ? platform->connection() : nullptr;
}

xcb_window_t rootWindow(xcb_connection_t *x11)
{
    const auto screens = xcb_setup_roots_iterator(xcb_get_setup(x11));
    return screens.rem ? screens.data->root : XCB_WINDOW_NONE;
}

xcb_atom_t atom(xcb_connection_t *x11, const QByteArray &name)
{
    const Reply<xcb_intern_atom_reply_t> value(
        xcb_intern_atom_reply(x11, xcb_intern_atom(x11, true, name.size(), name.constData()), nullptr), std::free);
    return value ? value->atom : XCB_ATOM_NONE;
}

Reply<xcb_get_property_reply_t> windowProperty(xcb_connection_t *x11, xcb_window_t window, xcb_atom_t name)
{
    return {xcb_get_property_reply(x11, xcb_get_property(x11, false, window, name,
                                                        XCB_GET_PROPERTY_TYPE_ANY, 0, 1024), nullptr), std::free};
}

QByteArray bytes(const Reply<xcb_get_property_reply_t> &reply)
{
    return reply && reply->format == 8
        ? QByteArray(static_cast<const char *>(xcb_get_property_value(reply.get())),
                     xcb_get_property_value_length(reply.get()))
        : QByteArray{};
}

bool checked(xcb_connection_t *x11, xcb_void_cookie_t cookie)
{
    const Reply<xcb_generic_error_t> error(xcb_request_check(x11, cookie), std::free);
    return !error;
}
}

DesktopWindows::DesktopWindows(QObject *parent) : QObject(parent)
{
    monitor_.setInterval(750);
    connect(&monitor_, &QTimer::timeout, this, [this] {
        auto *x11 = connection();
        if (!x11 || !id_)
            return;
        const Reply<xcb_get_window_attributes_reply_t> window(
            xcb_get_window_attributes_reply(x11, xcb_get_window_attributes(x11, id_), nullptr), std::free);
        if (!window)
            detach();
    });
}

DesktopWindows::~DesktopWindows()
{
    detach();
}

void DesktopWindows::setHostWindow(QWindow *window)
{
    host_ = window;
    host_->installEventFilter(this);
}

bool DesktopWindows::eventFilter(QObject *watched, QEvent *event)
{
    if (watched != host_ || !id_ || event->type() != QEvent::MouseButtonPress)
        return false;

    auto *x11 = connection();
    if (!x11)
        return false;

    const auto hostId = static_cast<xcb_window_t>(host_->winId());
    const Reply<xcb_get_input_focus_reply_t> focus(
        xcb_get_input_focus_reply(x11, xcb_get_input_focus(x11), nullptr), std::free);
    // A foreign child can leave X11 keyboard focus on itself after Qt Quick handles the next click.
    auto focused = focus ? focus->focus : static_cast<xcb_window_t>(XCB_WINDOW_NONE);
    while (focused > XCB_INPUT_FOCUS_POINTER_ROOT && focused != root_ && focused != hostId) {
        if (focused == id_) {
            xcb_set_input_focus(x11, XCB_INPUT_FOCUS_PARENT, hostId, XCB_CURRENT_TIME);
            xcb_flush(x11);
            break;
        }
        const Reply<xcb_query_tree_reply_t> tree(
            xcb_query_tree_reply(x11, xcb_query_tree(x11, focused), nullptr), std::free);
        if (!tree)
            break;
        focused = tree->parent;
    }
    return false;
}

QVariantMap DesktopWindows::list() const
{
    auto *x11 = connection();
    if (!x11)
        return {{"error", QStringLiteral("Для встраивания окон X11 откройте режим XWayland.")}};

    const auto root = rootWindow(x11);
    const auto managed = windowProperty(x11, root, atom(x11, "_NET_CLIENT_LIST"));
    QList<xcb_window_t> ids;
    if (managed && managed->format == 32) {
        const auto *begin = static_cast<const xcb_window_t *>(xcb_get_property_value(managed.get()));
        const auto count = xcb_get_property_value_length(managed.get()) / sizeof(xcb_window_t);
        for (size_t i = 0; i < count; ++i) {
            if (!ids.contains(begin[i]))
                ids.append(begin[i]);
        }
    }
    const Reply<xcb_query_tree_reply_t> tree(xcb_query_tree_reply(x11, xcb_query_tree(x11, root), nullptr), std::free);
    if (tree) {
        const auto *children = xcb_query_tree_children(tree.get());
        const auto count = xcb_query_tree_children_length(tree.get());
        for (int i = 0; i < count; ++i) {
            if (!ids.contains(children[i]))
                ids.append(children[i]);
        }
    }

    QVariantList windows;
    const auto nameAtom = atom(x11, "_NET_WM_NAME");
    for (const auto id : ids) {
        if (id == id_)
            continue;
        const Reply<xcb_get_window_attributes_reply_t> attrs(
            xcb_get_window_attributes_reply(x11, xcb_get_window_attributes(x11, id), nullptr), std::free);
        if (!attrs || attrs->override_redirect || attrs->_class == XCB_WINDOW_CLASS_INPUT_ONLY)
            continue;
        const auto classes = bytes(windowProperty(x11, id, XCB_ATOM_WM_CLASS)).split('\0');
        QString application;
        if (classes.size() > 1 && !classes.value(1).isEmpty())
            application = QString::fromUtf8(classes.value(1)).left(70);
        else if (!classes.isEmpty() && !classes.value(0).isEmpty())
            application = QString::fromUtf8(classes.value(0)).left(70);

        if (!application.isEmpty() && application.compare("wallfor", Qt::CaseInsensitive) == 0)
            continue;
        auto rawTitle = bytes(windowProperty(x11, id, nameAtom));
        if (rawTitle.isEmpty())
            rawTitle = bytes(windowProperty(x11, id, XCB_ATOM_WM_NAME));
        const auto title = QString::fromUtf8(rawTitle).left(160);

        if (title.startsWith(QStringLiteral("Qt Selection Owner")) ||
            title.startsWith(QStringLiteral("Qt Clipboard Requestor")) ||
            title.startsWith(QStringLiteral("xsettingsd")))
            continue;

        if (title.isEmpty() && application.isEmpty())
            continue;

        windows.append(QVariantMap{
            {"address", QString::number(id)},
            {"title", title.isEmpty() ? application : title},
            {"application", application.isEmpty() ? title : application}
        });
    }
    return {{"windows", windows}};
}

QString DesktopWindows::attach(const QString &address)
{
    auto *x11 = connection();
    bool valid = false;
    const auto id = address.toUInt(&valid);
    if (!x11 || !valid || !id)
        return QStringLiteral("Окно X11 недоступно.");

    const auto candidates = list().value("windows").toList();
    for (const auto &candidate : candidates) {
        const auto info = candidate.toMap();
        if (info.value("address").toString() != address)
            continue;

        const Reply<xcb_get_geometry_reply_t> box(
            xcb_get_geometry_reply(x11, xcb_get_geometry(x11, id), nullptr), std::free);
        if (!box)
            break;
        const Reply<xcb_translate_coordinates_reply_t> position(
            xcb_translate_coordinates_reply(x11, xcb_translate_coordinates(x11, id, box->root, 0, 0), nullptr),
            std::free);
        if (!position || !checked(x11, xcb_change_save_set_checked(x11, XCB_SET_MODE_INSERT, id)))
            break;

        auto *foreign = QWindow::fromWinId(id);
        if (!foreign) {
            xcb_change_save_set(x11, XCB_SET_MODE_DELETE, id);
            xcb_flush(x11);
            break;
        }

        detach();
        window_ = foreign;
        id_ = id;
        root_ = box->root;
        originalGeometry_ = QRect(position->dst_x, position->dst_y, box->width, box->height);
        title_ = info.value("title").toString();

        if (host_)
            foreign->setParent(host_);

        monitor_.start();
        emit windowChanged();
        return {};
    }
    return QStringLiteral("Это окно не удалось встроить или оно уже закрыто.");
}

void DesktopWindows::detach()
{
    if (!id_)
        return;

    monitor_.stop();
    const auto foreign = window_;
    window_.clear();
    title_.clear();
    emit windowChanged();

    if (auto *x11 = connection()) {
        const Reply<xcb_get_window_attributes_reply_t> stillOpen(
            xcb_get_window_attributes_reply(x11, xcb_get_window_attributes(x11, id_), nullptr), std::free);
        if (stillOpen) {
            xcb_reparent_window(x11, id_, root_, originalGeometry_.x(), originalGeometry_.y());
            const uint32_t size[] = {static_cast<uint32_t>(originalGeometry_.width()),
                                     static_cast<uint32_t>(originalGeometry_.height())};
            xcb_configure_window(x11, id_, XCB_CONFIG_WINDOW_WIDTH | XCB_CONFIG_WINDOW_HEIGHT, size);
            xcb_map_window(x11, id_);
            xcb_change_save_set(x11, XCB_SET_MODE_DELETE, id_);
            xcb_flush(x11);
        }
    }

    if (foreign) {
        foreign->setParent(nullptr);
        delete foreign.data();
    }
    id_ = XCB_WINDOW_NONE;
}
