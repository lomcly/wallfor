import QtQuick
import QtQuick.Layouts
import "../components"
import "../styles"

Rectangle {
    id: page
    required property var app
    required property string tabId
    color: Theme.canvas

    ColumnLayout {
        width: Math.min(570, Math.max(150, page.width - 44))
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.min(115, page.height * 0.16)
        spacing: 12

        Text {
            text: "Новая вкладка"
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: 21
            font.weight: Font.DemiBold
        }
        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: Theme.line
        }
        Repeater {
            model: [
                {label: "Открыть сайт или начать поиск", shortcut: "Ctrl+L", action: () => page.app.focusAddress(page.tabId)},
                {label: "Найти открытую вкладку", shortcut: "Ctrl+Shift+F", action: () => page.app.openTabSearch()}
            ]
            delegate: Rectangle {
                id: command
                required property var modelData
                Layout.fillWidth: true
                height: 34
                radius: Theme.radius
                color: pointer.hovered ? Theme.hover : Theme.surface
                border.color: pointer.hovered ? Theme.accent : Theme.line
                border.width: 1
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    Text {
                        Layout.fillWidth: true
                        text: command.modelData.label
                        color: Theme.text
                        font.family: Theme.family
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: parent.width > 240
                        text: command.modelData.shortcut
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 11
                    }
                }
                HoverHandler { id: pointer }
                TapHandler { onTapped: command.modelData.action() }
            }
        }

        Text {
            visible: !!app.state.bookmarks && app.state.bookmarks.length > 0
            Layout.topMargin: 12
            text: "Закладки"
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Rectangle {
            visible: !!app.state.bookmarks && app.state.bookmarks.length > 0
            Layout.fillWidth: true
            height: 1
            color: Theme.line
        }
        Repeater {
            model: (app.state.bookmarks || []).slice(0, 6)
            delegate: Rectangle {
                id: bmEntry
                required property var modelData
                Layout.fillWidth: true
                height: 36
                radius: Theme.radius
                color: bmHover.hovered ? Theme.hover : Theme.surface
                border.color: bmHover.hovered ? Theme.accent : Theme.line
                border.width: 1
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    spacing: 8
                    Icon { name: "bookmarkFilled"; width: 14; height: 14; ink: Theme.accent }
                    Text {
                        Layout.fillWidth: true
                        text: bmEntry.modelData.title
                        color: Theme.text
                        font.family: Theme.family
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: parent.width > 285
                        Layout.maximumWidth: parent.width * 0.38
                        text: core.host(bmEntry.modelData.url)
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
                HoverHandler { id: bmHover }
                TapHandler { onTapped: page.app.navigate(page.tabId, modelData.url) }
            }
        }

        Text {
            Layout.topMargin: 15
            text: "Недавние страницы"
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
        Text {
            visible: recent.count === 0
            Layout.fillWidth: true
            text: app.state.rememberHistory ? "В этом пространстве ещё нет истории." : "История отключена."
            color: Theme.muted
            font.family: Theme.family
            font.pixelSize: 12
            wrapMode: Text.Wrap
        }
        Repeater {
            id: recent
            model: app.workspace ? app.workspace.history.slice(0, 4) : []
            delegate: Rectangle {
                id: entry
                required property var modelData
                Layout.fillWidth: true
                height: 36
                radius: Theme.radius
                color: recentHover.hovered ? Theme.hover : Theme.surface
                border.color: recentHover.hovered ? Theme.accent : Theme.line
                border.width: 1
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10; anchors.rightMargin: 10
                    spacing: 8
                    Icon { name: "globe"; width: 14; height: 14; ink: Theme.muted }
                    Text {
                        Layout.fillWidth: true
                        text: entry.modelData.title
                        color: Theme.text
                        font.family: Theme.family
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: parent.width > 285
                        Layout.maximumWidth: parent.width * 0.38
                        text: core.host(entry.modelData.url)
                        color: Theme.muted
                        font.family: Theme.mono
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                }
                HoverHandler { id: recentHover }
                TapHandler { onTapped: page.app.navigate(page.tabId, modelData.url) }
            }
        }
    }
}
