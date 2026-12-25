import QtQuick
import QtQuick.Layouts
import "../styles"

RowLayout {
    property alias text: label.text
    property color ink: Theme.muted
    spacing: 7
    Rectangle { width: 6; height: 6; radius: 3; color: parent.ink }
    Text {
        id: label
        color: parent.ink
        font.family: Theme.family
        font.pixelSize: 11
        font.weight: Font.Medium
    }
}
