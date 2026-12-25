import QtQuick
import QtQuick.Controls
import "../styles"

Button {
    id: button
    property string iconName: ""
    property string tip: ""
    property bool selected: false
    property bool primary: false
    property bool outlined: false
    property bool leading: false
    property color ink: primary ? Theme.canvas : selected ? Theme.accent : Theme.secondary
    implicitHeight: 34
    implicitWidth: Math.max(34, contentItem.implicitWidth + (text ? 22 : 14))
    leftPadding: 10
    rightPadding: 10
    hoverEnabled: true
    Accessible.name: text || tip
    ToolTip.visible: hovered && !!tip && !down
    ToolTip.text: tip
    ToolTip.delay: 450

    scale: button.down ? 0.95 : (button.hovered ? 1.02 : 1.0)
    Behavior on scale {
        enabled: Theme.animations
        NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
    }

    background: Rectangle {
        radius: Theme.radius
        color: button.down ? (button.primary ? Theme.primaryPressed : button.selected ? Theme.accentPressed : Theme.pressed)
             : button.primary ? (button.hovered ? Theme.primaryHover : Theme.accent)
             : button.selected ? (button.hovered ? Theme.hover : Theme.accentSurface)
             : button.hovered ? Theme.hover
             : button.outlined ? Theme.surface : "transparent"
        border.width: button.activeFocus || button.outlined || button.down ? 1 : (button.hovered ? 1 : 0)
        border.color: button.activeFocus ? Theme.accent : button.down ? Qt.rgba(255,255,255,0.06) : button.hovered ? Qt.rgba(255,255,255,0.12) : Theme.line
        Behavior on color {
            enabled: Theme.animations && !button.down
            ColorAnimation { duration: Theme.motionDuration }
        }
        opacity: button.enabled ? 1 : 0.45
    }

    contentItem: Item {
        implicitWidth: contents.implicitWidth
        implicitHeight: contents.implicitHeight
        opacity: button.enabled ? 1 : 0.42
        transform: Translate {
            y: button.down ? 1 : 0
            Behavior on y {
                enabled: Theme.animations && !button.down
                NumberAnimation { duration: Theme.motionDuration; easing.type: Easing.OutCubic }
            }
        }
        Row {
            id: contents
            x: button.leading ? 1 : (parent.width-width)/2
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: button.iconName !== ""
                name: button.iconName
                ink: button.ink
                width: 16; height: 16
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: button.text !== ""
                text: button.text
                color: button.primary ? Theme.canvas : Theme.text
                font.family: Theme.family
                font.pixelSize: 13
                font.weight: button.primary ? Font.DemiBold : Font.Medium
            }
        }
    }
}
