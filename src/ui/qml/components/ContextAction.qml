import QtQuick
import QtQuick.Controls
import "../styles"

MenuItem {
    id: action
    implicitHeight: 34
    leftPadding: 9
    rightPadding: 9
    hoverEnabled: true

    background: Rectangle {
        radius: Theme.radius
        color: action.down ? Theme.pressed : action.highlighted || action.hovered ? Theme.hover : "transparent"
    }
    contentItem: Text {
        text: action.text
        font.family: Theme.family
        font.pixelSize: 13
        color: action.enabled ? Theme.text : Theme.muted
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
