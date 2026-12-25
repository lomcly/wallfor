import QtQuick
import QtQuick.Layouts
import "../styles"

Rectangle {
    id: toolbar
    required property var app
    readonly property var web: app.activeBrowser
    color: Theme.shell
    implicitHeight: 48
    function focusAddress() { address.focusAddress() }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 4
        ToolAction {
            iconName: "left"
            tip: "Назад · Alt+Left"
            implicitWidth: 30
            implicitHeight: 30
            enabled: toolbar.web && toolbar.web.canGoBack
            onClicked: toolbar.web.goBack()
        }
        ToolAction {
            iconName: "right"
            tip: "Вперёд · Alt+Right"
            implicitWidth: 30
            implicitHeight: 30
            enabled: toolbar.web && toolbar.web.canGoForward
            onClicked: toolbar.web.goForward()
        }
        ToolAction {
            iconName: toolbar.web && toolbar.web.loading ? "close" : "reload"
            tip: toolbar.web && toolbar.web.loading ? "Остановить" : "Обновить страницу · Ctrl+R"
            implicitWidth: 30
            implicitHeight: 30
            enabled: toolbar.web && toolbar.web.isWeb
            onClicked: toolbar.web.loading ? toolbar.web.stop() : toolbar.web.reload()
        }
        AddressBar {
            id: address
            Layout.fillWidth: true
            Layout.leftMargin: 4
            Layout.rightMargin: 4
            address: toolbar.web && toolbar.web.isWeb ? toolbar.web.url.toString() : ""
            securityIcon: toolbar.web && toolbar.web.isWeb ? (app.pageState === "https" ? "lock" : "warning") : "search"
            securityInk: app.pageState === "https" ? Theme.accent : toolbar.web && toolbar.web.isWeb ? Theme.warn : Theme.muted
            securityText: app.pageState === "https" ? "HTTPS" : app.pageState === "http" ? "HTTP" : ""
            siteAvailable: !!toolbar.web && toolbar.web.isWeb
            bookmarked: !!toolbar.web && toolbar.web.isWeb ? app.isBookmarked(toolbar.web.url.toString()) : false
            onBookmarkToggled: if (toolbar.web && toolbar.web.isWeb) app.toggleBookmark(toolbar.web.url.toString(), toolbar.web.title)
            onSiteSettingsRequested: app.openSiteSettings()
            onSubmitted: input => app.navigate(app.workspace.active, input)
        }
        ToolAction {
            visible: !!toolbar.web && toolbar.web.isWeb && Math.round((toolbar.web.zoomFactor || 1.0) * 100) !== 100
            text: Math.round((toolbar.web ? toolbar.web.zoomFactor : 1.0) * 100) + "%"
            tip: "Сбросить масштаб (100%) · Ctrl+0"
            implicitHeight: 28
            outlined: true
            onClicked: if (toolbar.web) toolbar.web.zoomReset()
        }
        ToolAction {
            visible: !!toolbar.web && toolbar.web.popupBlocked
            iconName: "warning"
            ink: Theme.warn
            tip: "Всплывающее окно заблокировано · разрешения сайта"
            implicitWidth: 30
            implicitHeight: 30
            onClicked: app.openSiteSettings()
        }
        ToolAction {
            iconName: "shield"
            tip: "Уровень безопасности Tor: " + (app.state.securityLevel === "safest" ? "Наивысший (JS выкл)" : app.state.securityLevel === "standard" ? "Стандартный" : "Безопасный (Средний)")
            ink: app.state.securityLevel === "safest" ? Theme.warn : Theme.accent
            implicitWidth: 30
            implicitHeight: 30
            outlined: true
            onClicked: app.togglePanel("settings")
        }
        ToolAction {
            iconName: "tor"
            tip: "Цепочка Tor · показать маршрут узлов и мост"
            ink: Theme.accent
            implicitWidth: 30
            implicitHeight: 30
            outlined: true
            onClicked: app.openTorCircuit()
        }
        ToolAction {
            iconName: "split"
            tip: "Разделить окно · Ctrl+Shift+S"
            implicitWidth: 30
            implicitHeight: 30
            selected: app.workspace && app.workspace.split.length > 1
            onClicked: app.splitWith("")
        }
        ToolAction {
            iconName: "download"
            tip: "Загрузки · Ctrl+J"
            implicitWidth: 30
            implicitHeight: 30
            selected: app.panel === "downloads"
            onClicked: app.togglePanel("downloads")
        }
        ToolAction {
            iconName: "activity"
            tip: core.traffic.recording ? "Трафик Chromium · идёт запись" : "Трафик Chromium"
            ink: core.traffic.recording ? Theme.accent : Theme.secondary
            implicitWidth: 30
            implicitHeight: 30
            selected: app.panel === "traffic"
            onClicked: app.togglePanel("traffic")
        }
    }
    Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.line }
    Rectangle {
        visible: toolbar.web && toolbar.web.loading
        width: parent.width * (toolbar.web ? toolbar.web.loadProgress : 0) / 100
        height: 2
        anchors.bottom: parent.bottom
        color: Theme.accent
    }
}
