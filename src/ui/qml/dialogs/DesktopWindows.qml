import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: picker
    property var windows: []
    property string errorMessage: ""
    property var draggedWindow: null
    property point dragPosition: Qt.point(0, 0)
    property bool overTarget: false

    width: Math.min(650, parent.width - 30)
    height: Math.min(core.x11Host ? 460 : 174, parent.height - 30)
    anchors.centerIn: parent
    padding: 14
    modal: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    background: Rectangle { radius: 7; color: Theme.surface; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#990c0e11" }

    function refresh() {
        if (!core.x11Host) return
        const result = core.embeddedWindows.list()
        windows = result.windows || []
        errorMessage = result.error || ""
    }
    function bring(address) {
        const failure = core.embeddedWindows.attach(address)
        if (failure) errorMessage = failure
        else close()
    }
    onOpened: {
        search.clear()
        refresh()
        search.forceActiveFocus()
    }
    onClosed: {
        windows = []
        draggedWindow = null
        overTarget = false
    }

    contentItem: Item {
        id: surface
        ColumnLayout {
            anchors.fill: parent
            spacing: 9

            RowLayout {
                Layout.fillWidth: true
                Label {
                    Layout.fillWidth: true
                    text: core.x11Host ? "Встроить окно X11" : "Встраивание окон"
                    color: Theme.text
                    font.pixelSize: 17
                    font.weight: Font.DemiBold
                }
                ToolAction { visible: core.x11Host; iconName: "reload"; tip: "Обновить список окон"; onClicked: picker.refresh() }
                ToolAction { iconName: "close"; tip: "Закрыть"; onClicked: picker.close() }
            }
            Label {
                visible: !core.x11Host
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                color: Theme.secondary
                text: "Окна X11, в том числе Telegram в XWayland, можно встроить в рабочую область. Wallfor переключится на временный гостевой профиль с системным маршрутом."
            }
            ToolAction {
                visible: !core.x11Host
                enabled: !core.modeChanging
                text: "Перейти в режим XWayland"
                outlined: true
                onClicked: {
                    const failure = core.openX11Host()
                    if (failure) picker.errorMessage = failure
                    else picker.close()
                }
            }
            TextField {
                id: search
                visible: core.x11Host
                Layout.fillWidth: true
                implicitHeight: 37
                placeholderText: "Найти приложение или окно"
                placeholderTextColor: Theme.muted
                color: Theme.text
                background: Rectangle { radius: Theme.radius; color: Theme.canvas; border.color: search.activeFocus ? Theme.accent : Theme.line }
                onAccepted: if (list.count === 1) picker.bring(list.model[0].address)
            }
            RowLayout {
                visible: core.x11Host
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 10

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 3
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    model: picker.windows.filter(item => {
                        const query = search.text.trim().toLowerCase()
                        return (item.title + " " + item.application).toLowerCase().includes(query)
                    })

                    Label {
                        visible: list.count === 0 && !picker.errorMessage
                        x: 8
                        y: 9
                        text: "Окна не найдены"
                        color: Theme.muted
                    }

                    delegate: ItemDelegate {
                        id: entry
                        required property var modelData
                        width: list.width - 5
                        height: 46
                        padding: 7
                        hoverEnabled: true
                        Accessible.name: "Встроить · " + modelData.title
                        onClicked: picker.bring(modelData.address)

                        background: Rectangle {
                            radius: Theme.radius
                            color: entry.down || drag.active ? Theme.pressed
                                 : entry.hovered || entry.activeFocus ? Theme.hover : "transparent"
                        }
                        contentItem: RowLayout {
                            spacing: 8
                            Icon { name: "tab"; width: 16; height: 16 }
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1
                                Label {
                                    Layout.fillWidth: true
                                    text: entry.modelData.title
                                    textFormat: Text.PlainText
                                    color: Theme.text
                                    elide: Text.ElideRight
                                }
                                Label {
                                    Layout.fillWidth: true
                                    text: entry.modelData.application
                                    textFormat: Text.PlainText
                                    color: Theme.muted
                                    elide: Text.ElideRight
                                    font.pixelSize: 11
                                }
                            }
                            Icon { name: "arrow"; width: 15; height: 15 }
                        }
                        DragHandler {
                            id: drag
                            target: null
                            onActiveChanged: {
                                if (active) {
                                    picker.draggedWindow = entry.modelData
                                    trackPosition()
                                } else if (picker.draggedWindow && picker.draggedWindow.address === entry.modelData.address) {
                                    const address = entry.modelData.address
                                    const dropped = picker.overTarget
                                    picker.draggedWindow = null
                                    picker.overTarget = false
                                    if (dropped) picker.bring(address)
                                }
                            }
                            onCentroidChanged: if (active) trackPosition()
                            function trackPosition() {
                                const point = entry.mapToItem(surface, centroid.position.x, centroid.position.y)
                                picker.dragPosition = point
                                const targetPoint = surface.mapToItem(dropTarget, point.x, point.y)
                                picker.overTarget = dropTarget.contains(targetPoint)
                            }
                        }
                    }
                }

                Rectangle {
                    id: dropTarget
                    Layout.preferredWidth: Math.min(166, surface.width * 0.3)
                    Layout.fillHeight: true
                    radius: Theme.radius
                    color: picker.overTarget ? Theme.accentSurface : Theme.canvas
                    border.color: picker.overTarget ? Theme.accent : Theme.line

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 15
                        spacing: 7
                        Icon {
                            Layout.alignment: Qt.AlignHCenter
                            name: "split"; ink: picker.overTarget ? Theme.accent : Theme.muted
                            width: 22; height: 22
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "Встроить в Wallfor"
                            wrapMode: Text.Wrap
                            color: Theme.text
                        }
                        Label {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: "Перетащите окно сюда"
                            wrapMode: Text.Wrap
                            color: Theme.muted
                            font.pixelSize: 11
                        }
                    }
                }
            }

            Label {
                visible: picker.errorMessage !== ""
                Layout.fillWidth: true
                text: picker.errorMessage
                wrapMode: Text.Wrap
                color: Theme.warn
            }
        }

        Rectangle {
            visible: !!picker.draggedWindow
            z: 2
            x: Math.max(0, Math.min(surface.width - width, picker.dragPosition.x + 8))
            y: Math.max(0, Math.min(surface.height - height, picker.dragPosition.y + 8))
            width: Math.min(205, surface.width)
            height: 29
            radius: Theme.radius
            border.color: Theme.accent
            color: Theme.surface

            Label {
                anchors.fill: parent
                anchors.margins: 6
                text: picker.draggedWindow ? picker.draggedWindow.title : ""
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
            }
        }
    }
}
