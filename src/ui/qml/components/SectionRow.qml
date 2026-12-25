import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

Button {
    id: entry
    property string iconName
    property bool selected
    property string shortcutHint
    implicitHeight: 32
    leftPadding: 9
    rightPadding: 8
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius
        color: entry.down ? Theme.pressed
             : entry.hovered ? Theme.hover
             : entry.selected ? Theme.raised : "transparent"
        border.width: entry.activeFocus || entry.down ? 1 : 0
        border.color: entry.activeFocus ? Theme.accent : Theme.line
        Behavior on color {
            enabled: Theme.animations && !entry.down
            ColorAnimation { duration: Theme.motionDuration }
        }

        Rectangle {
            visible: entry.selected
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 2; height: 15; radius: 1
            color: Theme.accent
        }
    }

    contentItem: RowLayout {
        spacing: 9
        transform: Translate {
            y: entry.down ? 1 : 0
            Behavior on y {
                enabled: Theme.animations && !entry.down
                NumberAnimation { duration: Theme.motionDuration; easing.type: Easing.OutCubic }
            }
        }
        Icon {
            name: entry.iconName
            ink: entry.selected || entry.hovered ? Theme.text : Theme.muted
            width: 16; height: 16
        }
        Text {
            Layout.fillWidth: true
            text: entry.text
            color: entry.selected ? Theme.text : Theme.secondary
            font.family: Theme.family
            font.pixelSize: 13
            font.weight: entry.selected ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }
        Text {
            visible: text !== ""
            text: entry.shortcutHint
            color: Theme.muted
            font.family: Theme.mono
            font.pixelSize: 11
        }
    }
}
