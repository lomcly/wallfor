import QtQuick
import QtQuick.Controls
import QtQml.Models
import QtQuick.Layouts
import "../styles"

Rectangle {
    id: sidebar
    required property var app
    color: Theme.shell
    implicitWidth: 216

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: 7
        spacing: 4

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 7
            Layout.rightMargin: 6
            spacing: 3
            ToolAction {
                id: switchSpace
                Layout.fillWidth: true
                leading: true
                implicitHeight: 31
                tip: "Выбрать рабочее пространство"
                text: app.workspace ? app.workspace.name : ""
                selected: spaces.opened
                onClicked: spaces.popup(switchSpace, 0, switchSpace.height + 4)

                contentItem: RowLayout {
                    spacing: 7
                    Icon {
                        name: "down"
                        ink: switchSpace.ink
                        width: 14
                        height: 14
                    }
                    Text {
                        Layout.fillWidth: true
                        text: switchSpace.text
                        color: Theme.text
                        font.family: Theme.family
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                    }
                }

                Menu {
                    id: spaces
                    width: sidebar.width - 14
                    padding: 4
                    spacing: 2

                    background: Rectangle {
                        radius: Theme.radius
                        color: Theme.surface
                        border.color: Theme.line
                    }

                    Instantiator {
                        model: app.state.workspaces || []
                        delegate: MenuItem {
                            id: spaceItem
                            required property var modelData
                            readonly property bool current: app.workspace && app.workspace.id === modelData.id
                            text: modelData.name
                            implicitHeight: 31
                            padding: 0
                            leftPadding: 8
                            rightPadding: 8
                            Accessible.description: current ? "Текущее рабочее пространство" : ""

                            background: Rectangle {
                                radius: Theme.radius
                                color: spaceItem.down ? Theme.pressed : spaceItem.highlighted ? Theme.hover
                                       : spaceItem.current ? Theme.raised : "transparent"
                            }
                            contentItem: RowLayout {
                                spacing: 8
                                Icon {
                                    name: "space"
                                    ink: spaceItem.current ? Theme.accent : Theme.muted
                                    width: 14
                                    height: 14
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: spaceItem.text
                                    color: spaceItem.current || spaceItem.highlighted ? Theme.text : Theme.secondary
                                    font.family: Theme.family
                                    font.pixelSize: 13
                                    font.weight: spaceItem.current ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideRight
                                }
                                Icon {
                                    visible: spaceItem.current
                                    name: "check"
                                    ink: Theme.accent
                                    width: 13
                                    height: 13
                                }
                            }
                            onTriggered: app.selectWorkspace(modelData.id)
                        }
                        onObjectAdded: (index, object) => spaces.insertItem(index, object)
                        onObjectRemoved: (index, object) => spaces.removeItem(object)
                    }
                }
            }
            ToolAction {
                iconName: "plus"
                implicitHeight: 30
                visible: !core.isolatedProfileId
                tip: "Новое рабочее пространство"
                onClicked: app.createWorkspaceDialog()
            }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line; Layout.bottomMargin: 3 }
        RowLayout {
            visible: app.state.horizontalTabs !== true
            Layout.fillWidth: true
            Layout.leftMargin: 14
            Layout.rightMargin: 6
            SectionLabel { Layout.fillWidth: true; text: "Вкладки" }
            ToolAction { iconName: "findTab"; tip: "Поиск по вкладкам · Ctrl+Shift+F"; implicitHeight: 27; onClicked: app.openTabSearch() }
            ToolAction { iconName: "newTab"; tip: "Новая вкладка · Ctrl+T"; implicitHeight: 27; onClicked: app.openBlankTab() }
        }
        Loader {
            Layout.leftMargin: 6
            Layout.rightMargin: 6
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: !app.state.horizontalTabs
            visible: active
            sourceComponent: WorkspaceTabs { app: sidebar.app }
        }
        Item { Layout.fillHeight: true; visible: app.state.horizontalTabs === true }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line; Layout.bottomMargin: 3 }
        SectionLabel { Layout.leftMargin: 14; Layout.topMargin: 2; Layout.bottomMargin: 2; text: "Разделы" }
        Repeater {
            model: app.sections.filter(section => section.pinned)
            delegate: SectionRow {
                required property var modelData
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.fillWidth: true
                text: modelData.label
                iconName: modelData.icon
                selected: app.panel === modelData.id
                onClicked: app.openPanel(modelData.id)
            }
        }
        Item { implicitHeight: 4 }
    }
    Rectangle { width: 1; height: parent.height; anchors.right: parent.right; color: Theme.line }
}
