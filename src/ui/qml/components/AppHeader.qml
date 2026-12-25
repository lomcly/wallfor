import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../styles"

Rectangle {
    id: header
    required property var app
    color: Theme.shell
    implicitHeight: 40

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 13
        anchors.rightMargin: 10
        spacing: 9

        Image { source: "qrc:/brand/wallfor.png"; Layout.preferredWidth: 22; Layout.preferredHeight: 22; mipmap: true }
        Text { text: "Wallfor"; color: Theme.text; font.family: Theme.family; font.pixelSize: 13; font.weight: Font.DemiBold }
        Rectangle { width: 1; height: 16; color: Theme.line; Layout.leftMargin: 5 }
        ToolAction { iconName: "sidebar"; tip: "Боковая панель · Ctrl+B"; implicitHeight: 29; onClicked: app.toggleSidebar() }
        ToolAction {
            id: tabsPlacement
            iconName: "tabs"
            text: app.state.horizontalTabs || app.state.sidebar === false ? "Вкладки сверху" : "Вкладки слева"
            tip: "Положение панели вкладок"
            implicitHeight: 29
            selected: positionMenu.opened
            onClicked: positionMenu.popup(tabsPlacement, 0, tabsPlacement.height + 4)

            Menu {
                id: positionMenu
                width: 168
                padding: 4
                spacing: 2
                background: Rectangle { radius: Theme.radius; color: Theme.surface; border.color: Theme.line }

                PlacementItem {
                    text: "Слева"
                    placementIcon: "tabsLeft"
                    chosen: !app.state.horizontalTabs && app.state.sidebar !== false
                    onTriggered: app.setTabPlacement(false)
                }
                PlacementItem {
                    text: "Сверху"
                    placementIcon: "tabsTop"
                    chosen: app.state.horizontalTabs === true || app.state.sidebar === false
                    onTriggered: app.setTabPlacement(true)
                }
            }
        }
        Text {
            visible: app.state.sidebar === false
            text: app.workspace ? app.workspace.name : ""
            color: Theme.secondary; font.family: Theme.family; font.pixelSize: 12
            elide: Text.ElideRight
        }

        Item { Layout.fillWidth: true }
        RowLayout {
            spacing: 6
            Icon {
                name: "tor"
                ink: Theme.accent
                width: 15; height: 15
            }
            Text {
                text: "Tor SOCKS5"
                color: Theme.accent
                font.family: Theme.family
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
        ToolAction {
            visible: app.hasEmbeddedApp && app.embeddedAppCollapsed
            iconName: "windows"
            text: "Показать приложение"
            implicitHeight: 29
            onClicked: app.embeddedAppCollapsed = false
        }
        ToolAction {
            visible: core.desktopWindowsAvailable
            iconName: core.embeddedWindows.window ? "external" : "windows"
            text: core.embeddedWindows.window ? "Отсоединить" : "Окна"
            tip: core.embeddedWindows.window ? core.embeddedWindows.title : "Встроить окно X11"
            implicitHeight: 29
            onClicked: app.openDesktopWindows()
        }
        ToolAction {
            iconName: "sections"; text: "Разделы"; tip: "Быстрый переход · Ctrl+K"; implicitHeight: 29
            onClicked: app.openSectionPicker()
        }
    }
    Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: Theme.line }

    component PlacementItem: MenuItem {
        id: entry
        property string placementIcon
        property bool chosen
        implicitHeight: 31
        padding: 0
        leftPadding: 8
        rightPadding: 8
        Accessible.description: chosen ? "Текущее положение вкладок" : ""

        background: Rectangle {
            radius: Theme.radius
            color: entry.down ? Theme.pressed : entry.highlighted ? Theme.hover : entry.chosen ? Theme.raised : "transparent"
        }
        contentItem: RowLayout {
            spacing: 8
            Icon { name: entry.placementIcon; ink: entry.chosen ? Theme.accent : Theme.muted; width: 15; height: 15 }
            Label { Layout.fillWidth: true; text: entry.text; color: Theme.text; font.pixelSize: 13 }
            Icon { visible: entry.chosen; name: "check"; ink: Theme.accent; width: 13; height: 13 }
        }
    }
}
