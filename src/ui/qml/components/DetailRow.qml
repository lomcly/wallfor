import QtQuick
import QtQuick.Layouts
import "../styles"

Item {
    id: entry
    property string iconName: ""
    property string title: ""
    property string detail: ""
    property color tone: Theme.secondary
    implicitHeight: body.implicitHeight + 15

    RowLayout {
        id: body
        width: parent.width
        y: 3
        spacing: 9
        Icon {
            visible: entry.iconName !== ""
            Layout.alignment: Qt.AlignTop
            name: entry.iconName
            ink: Theme.muted
            width: 15; height: 15
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Text {
                Layout.fillWidth: true
                text: entry.title
                color: Theme.text
                font.family: Theme.family
                font.pixelSize: 12
                font.weight: Font.Medium
                wrapMode: Text.Wrap
            }
            Text {
                visible: text !== ""
                Layout.fillWidth: true
                text: entry.detail
                color: entry.tone
                font.family: Theme.family
                font.pixelSize: 12
                wrapMode: Text.Wrap
            }
        }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
}
