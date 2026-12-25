import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

ColumnLayout {
    id: pane
    required property var applicationWindow
    required property string title
    signal hideRequested()
    spacing: 0

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 34
        color: Theme.shell

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 5
            spacing: 7

            Icon { name: "windows"; width: 14; height: 14 }
            Label {
                Layout.fillWidth: true
                text: pane.title || "Встроенное приложение"
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Theme.text
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            ToolAction {
                text: "Скрыть"
                tip: "Освободить место для браузера"
                implicitHeight: 27
                onClicked: pane.hideRequested()
            }
        }
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        color: Theme.canvas

        WindowContainer {
            anchors.fill: parent
            window: pane.applicationWindow
        }
    }
}
