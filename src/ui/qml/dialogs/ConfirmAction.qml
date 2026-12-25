import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: dialog
    property string message
    property string acceptText: "Подтвердить"
    modal: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    width: Math.min(490, parent.width - 32)
    anchors.centerIn: parent
    padding: 18
    background: Rectangle { radius: 9; color: Theme.surface; border.color: Theme.line }
    header: Text {
        topPadding: 18; leftPadding: 18; rightPadding: 18
        text: dialog.title
        color: Theme.text
        font.family: Theme.family
        font.pixelSize: 19
        font.weight: Font.DemiBold
    }
    contentItem: Text {
        text: dialog.message
        color: Theme.secondary
        font.family: Theme.family
        font.pixelSize: 13
        wrapMode: Text.Wrap
    }
    footer: RowLayout {
        spacing: 8
        Item { Layout.fillWidth: true }
        ToolAction { text: "Отмена"; outlined: true; Layout.bottomMargin: 15; onClicked: dialog.reject() }
        ToolAction {
            text: dialog.acceptText; primary: true
            Layout.bottomMargin: 15; Layout.rightMargin: 15
            onClicked: dialog.accept()
        }
    }
    Overlay.modal: Rectangle { color: "#990c0e11" }
}
