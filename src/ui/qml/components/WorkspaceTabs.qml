import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

Item {
    id: bar
    required property var app
    property bool horizontal: false
    implicitHeight: horizontal ? 44 : list.contentHeight
    property string movingId: ""
    property int destination: -1

    readonly property int activeIndex: app.workspace
        ? app.workspace.tabs.findIndex(tab => tab.id === app.workspace.active) : -1

    function revealActiveTab() {
        if (activeIndex >= 0)
            list.positionViewAtIndex(activeIndex, ListView.Contain)
    }

    onActiveIndexChanged: Qt.callLater(revealActiveTab)
    Component.onCompleted: Qt.callLater(revealActiveTab)

    ListView {
        id: list
        anchors.fill: parent
        spacing: 4
        clip: true
        ScrollBar.horizontal: ScrollBar {
            policy: bar.horizontal ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff
            height: 4
        }
        ScrollBar.vertical: ScrollBar {
            policy: bar.horizontal ? ScrollBar.AlwaysOff : ScrollBar.AsNeeded
            width: 4
        }
        orientation: bar.horizontal ? ListView.Horizontal : ListView.Vertical
        model: app.workspace ? app.workspace.tabs : []
        boundsBehavior: Flickable.StopAtBounds
        delegate: Rectangle {
            id: tab
            required property var modelData
            required property int index
            readonly property bool active: app.workspace && app.workspace.active === modelData.id
            readonly property var webView: app.browserForTab(tab.modelData.id)
            readonly property bool isAudible: !!webView && webView.recentlyAudible
            readonly property bool isMuted: !!webView && webView.audioMuted
            width: bar.horizontal ? Math.min(205, Math.max(128, (list.width - list.spacing * Math.max(0, list.count - 1)) / Math.max(4, list.count))) : list.width
            height: bar.horizontal ? 34 : 34
            radius: Theme.radius
            scale: selectTap.pressed ? 0.97 : (hover.hovered ? 1.01 : 1.0)
            Behavior on scale {
                enabled: Theme.animations
                NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
            }
            color: selectTap.pressed ? Theme.pressed : active ? Theme.surface : hover.hovered ? Theme.hover : "transparent"
            Behavior on color {
                enabled: Theme.animations && !selectTap.pressed
                ColorAnimation { duration: Theme.motionDuration }
            }
            border.width: active ? 1 : (hover.hovered ? 1 : 0)
            border.color: active ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.4) : hover.hovered ? Qt.rgba(255,255,255,0.08) : "transparent"
            ToolTip.visible: hover.hovered && title.truncated
            ToolTip.text: modelData.title
            ToolTip.delay: 450

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 6
                spacing: 7

                Item {
                    Layout.preferredWidth: 16
                    Layout.preferredHeight: 16
                    width: 16
                    height: 16
                    Layout.alignment: Qt.AlignVCenter

                    Image {
                        id: favImg
                        anchors.fill: parent
                        visible: !!tab.modelData.icon && tab.modelData.icon !== "" && status === Image.Ready
                        source: tab.modelData.icon || ""
                        sourceSize.width: 32
                        sourceSize.height: 32
                        fillMode: Image.PreserveAspectFit
                        mipmap: true
                    }
                    Icon {
                        anchors.centerIn: parent
                        width: 14; height: 14
                        visible: !favImg.visible
                        name: app.workspace && app.workspace.split.indexOf(tab.modelData.id) >= 0 ? "split" : tab.modelData.url ? "globe" : "tab"
                        ink: tab.active ? Theme.text : Theme.muted
                    }
                }
                Text {
                    id: title
                    Layout.fillWidth: true
                    color: tab.active ? Theme.text : Theme.secondary
                    font.family: Theme.family
                    font.pixelSize: 12
                    font.weight: tab.active ? Font.Medium : Font.Normal
                    text: tab.modelData.title
                    elide: Text.ElideRight
                }
                ToolAction {
                    visible: tab.isAudible || tab.isMuted
                    iconName: tab.isMuted ? "audioMuted" : "audio"
                    ink: tab.isMuted ? Theme.warn : Theme.accent
                    tip: tab.isMuted ? "Включить звук на вкладке" : "Отключить звук на вкладке"
                    Layout.preferredWidth: 20
                    Layout.preferredHeight: 20
                    onClicked: app.toggleTabMute(tab.modelData.id)
                }
                Rectangle {
                    id: closeBtn
                    Layout.preferredWidth: 22
                    Layout.preferredHeight: 22
                    radius: 11
                    color: closeTap.pressed ? Theme.pressed : closeHover.hovered ? Theme.hover : "transparent"
                    opacity: tab.active || hover.hovered || closeHover.hovered ? 0.9 : 0
                    Behavior on opacity {
                        enabled: Theme.animations
                        NumberAnimation { duration: Theme.motionDuration }
                    }
                    Icon {
                        anchors.centerIn: parent
                        width: 13; height: 13
                        name: "close"
                        ink: closeHover.hovered ? Theme.text : Theme.secondary
                    }
                    HoverHandler { id: closeHover }
                    TapHandler {
                        id: closeTap
                        onTapped: app.closeTab(tab.modelData.id)
                    }
                    ToolTip.visible: closeHover.hovered
                    ToolTip.text: "Закрыть вкладку · Ctrl+W"
                    ToolTip.delay: 350
                }
            }
            HoverHandler { id: hover }
            TapHandler { id: selectTap; acceptedButtons: Qt.LeftButton; onTapped: app.selectTab(tab.modelData.id) }
            TapHandler {
                acceptedButtons: Qt.MiddleButton
                onTapped: app.closeTab(tab.modelData.id)
            }
            TapHandler {
                acceptedButtons: Qt.RightButton
                onTapped: {
                    app.contextTab = tab.modelData.id
                    menu.popup()
                }
            }
            DragHandler {
                id: drag
                target: null
                xAxis.enabled: bar.horizontal
                yAxis.enabled: !bar.horizontal
                onActiveChanged: {
                    if (active) {
                        bar.movingId = tab.modelData.id
                        bar.destination = tab.index
                    } else if (bar.movingId) {
                        const id = bar.movingId
                        const to = bar.destination
                        bar.movingId = ""
                        bar.destination = -1
                        if (to >= 0) app.moveTab(id, to)
                    }
                }
                onTranslationChanged: {
                    if (!active) return
                    const point = tab.mapToItem(list.contentItem, centroid.position.x, centroid.position.y)
                    const axis = bar.horizontal ? point.x : point.y
                    const size = bar.horizontal ? tab.width : tab.height
                    bar.destination = Math.max(0, Math.min(list.count - 1, Math.floor(axis / (size + list.spacing))))
                }
            }
        }
    }
    Menu {
        id: menu
        width: 238
        padding: 4
        background: Rectangle { radius: Theme.radius; color: Theme.surface; border.color: Theme.line }
        ContextAction { text: "Открыть в разделённом виде"; onTriggered: app.splitWith(app.contextTab) }
        ContextAction {
            text: "Дублировать вкладку"
            onTriggered: app.duplicateTab(app.contextTab)
        }
        ContextAction {
            text: "Перезагрузить вкладку"
            onTriggered: {
                const view = app.browserForTab(app.contextTab)
                if (view) view.reload()
            }
        }
        ContextAction {
            text: {
                const view = app.browserForTab(app.contextTab)
                return view && view.audioMuted ? "Включить звук" : "Отключить звук"
            }
            enabled: {
                const view = app.browserForTab(app.contextTab)
                return !!view && (view.recentlyAudible || view.audioMuted)
            }
            onTriggered: app.toggleTabMute(app.contextTab)
        }
        MenuSeparator {}
        ContextAction { text: "Закрыть вкладку"; onTriggered: app.closeTab(app.contextTab) }
        ContextAction {
            text: "Закрыть остальные"
            enabled: list.count > 1
            onTriggered: app.closeTabsAround(app.contextTab, "others")
        }
        ContextAction {
            text: bar.horizontal ? "Закрыть вкладки справа" : "Закрыть вкладки ниже"
            enabled: list.count > 1 && app.workspace.tabs[list.count - 1].id !== app.contextTab
            onTriggered: app.closeTabsAround(app.contextTab, "after")
        }
        ContextAction { text: "Закрыть все вкладки"; onTriggered: app.closeTabsAround(app.contextTab, "all") }
        MenuSeparator {}
        ContextAction {
            text: "Вернуть закрытую вкладку"
            enabled: !!app.recentlyClosed[app.workspace?.id]?.length
            onTriggered: app.restoreTab()
        }
    }
}
