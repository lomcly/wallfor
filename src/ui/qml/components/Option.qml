import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

RowLayout {
    id: option
    property string title
    property string detail
    property bool checked
    signal toggled(bool enabled)
    spacing: 8

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 3
        Text {
            Layout.fillWidth: true
            text: option.title
            color: Theme.text
            wrapMode: Text.Wrap
            font.family: Theme.family
            font.pixelSize: 13
        }
        Text {
            Layout.fillWidth: true
            text: option.detail
            color: Theme.muted
            wrapMode: Text.Wrap
            font.family: Theme.family
            font.pixelSize: 11
        }
    }
    Switch {
        id: toggle
        Accessible.name: option.title
        checked: option.checked
        indicator: Rectangle {
            implicitWidth: 34
            implicitHeight: 18
            x: toggle.leftPadding
            y: (toggle.height - height) / 2
            radius: height / 2
            color: toggle.checked ? Theme.accent : Theme.raised
            border.color: toggle.activeFocus || toggle.checked ? Theme.accent : Theme.line
            border.width: toggle.activeFocus ? 2 : 1

            Behavior on color {
                enabled: Theme.animations
                ColorAnimation { duration: Theme.motionDuration }
            }
            Rectangle {
                width: toggle.down ? 15 : 12
                height: 12
                radius: 6
                y: 3
                x: toggle.checked ? parent.width - width - 3 : 3
                color: toggle.checked ? Theme.canvas : Theme.secondary
                Behavior on x {
                    enabled: Theme.animations
                    NumberAnimation { duration: 120; easing.type: Easing.OutCubic }
                }
                Behavior on width {
                    enabled: Theme.animations
                    NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                }
            }
        }
        onToggled: option.toggled(checked)
    }
}
