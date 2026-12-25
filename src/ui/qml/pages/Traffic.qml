import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../dialogs"
import "../styles"

ColumnLayout {
    id: page
    required property var app
    readonly property var monitor: core.traffic
    property bool following: true
    spacing: 0

    function revealLatest() {
        if (following)
            list.positionViewAtEnd()
    }

    Connections {
        target: page.monitor
        function onEntriesChanged() { Qt.callLater(page.revealLatest) }
    }
    Component.onCompleted: Qt.callLater(revealLatest)

    ColumnLayout {
        Layout.fillWidth: true
        Layout.margins: 12
        spacing: 7

        Label {
            Layout.fillWidth: true
            text: "Запросы Chromium в этом окне · до 250 записей в памяти."
            wrapMode: Text.Wrap
            color: Theme.muted
            font.pixelSize: 12
        }
        Label {
            visible: !!core.activeProxy
            Layout.fillWidth: true
            text: "Прокси · " + core.activeProxy
            elide: Text.ElideRight
            color: Theme.secondary
            font.pixelSize: 12
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            ToolAction {
                outlined: true
                text: page.monitor.recording ? "Пауза" : list.count ? "Продолжить" : "Начать запись"
                onClicked: page.monitor.recording = !page.monitor.recording
            }
            ToolAction {
                text: "Очистить"
                enabled: list.count > 0
                onClicked: page.monitor.clear()
            }
            Item { Layout.fillWidth: true }
            Label {
                text: String(list.count)
                color: Theme.muted
                font.pixelSize: 12
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 4
            ToolAction {
                iconName: "down"
                text: "За новыми"
                tip: "Автопрокрутка к последнему запросу"
                selected: page.following
                implicitHeight: 29
                onClicked: {
                    page.following = !page.following
                    page.revealLatest()
                }
            }
            ToolAction {
                text: "DevTools"
                tip: localDevToolsAvailable ? "Сетевой инспектор активной вкладки" : "Требуются ресурсы Chromium DevTools для Qt WebEngine"
                implicitHeight: 29
                enabled: localDevToolsAvailable && page.app.activeBrowser && page.app.activeBrowser.isWeb
                onClicked: page.app.openTrafficInspector()
            }
        }
    }

    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
    Label {
        visible: list.count === 0
        Layout.fillWidth: true
        Layout.margins: 12
        text: page.monitor.recording ? "Пока нет запросов." : "Запись выключена."
        color: Theme.muted
        font.pixelSize: 12
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.fillHeight: true
        model: page.monitor
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        onMovementStarted: page.following = false

        delegate: ItemDelegate {
            id: row
            required property var entry
            width: list.width
            height: 47
            padding: 0
            hoverEnabled: true
            Accessible.name: entry.method + " " + entry.destination + entry.path
            onClicked: {
                details.request = entry
                details.open()
            }

            background: Rectangle {
                color: row.down ? Theme.pressed : row.hovered || row.activeFocus ? Theme.hover : "transparent"
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
            }

            contentItem: ColumnLayout {
                spacing: 2

                Label {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    Layout.leftMargin: 12
                    Layout.rightMargin: 14
                    text: row.entry.destination + row.entry.path
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.pixelSize: 12
                    font.weight: row.entry.navigation ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                }
                Label {
                    Layout.fillWidth: true
                    Layout.bottomMargin: 6
                    Layout.leftMargin: 12
                    Layout.rightMargin: 14
                    text: row.entry.time + " · " + row.entry.method + " · " + row.entry.profile
                    textFormat: Text.PlainText
                    color: Theme.muted
                    font.pixelSize: 11
                    elide: Text.ElideRight
                }
            }
        }
    }

    TrafficRequestDialog {
        id: details
        parent: Overlay.overlay
        inspectorAvailable: localDevToolsAvailable && page.app.activeBrowser && page.app.activeBrowser.isWeb
        onInspect: {
            close()
            page.app.openTrafficInspector()
        }
    }
}
