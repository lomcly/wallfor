import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: dialog
    property bool profile: false
    signal created(string name, bool temporary)
    modal: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    width: Math.min(440, parent.width - 32)
    anchors.centerIn: parent
    padding: 16
    background: Rectangle { radius: 9; color: Theme.surface; border.color: Theme.line }
    header: Text {
        topPadding: 16; leftPadding: 16; text: dialog.title; color: Theme.text
        font.family: Theme.family; font.pixelSize: 19; font.weight: Font.DemiBold
    }
    contentItem: ColumnLayout {
        TextField {
            id: label
            Layout.fillWidth: true
            implicitHeight: 38
            placeholderText: "Название"
            placeholderTextColor: Theme.muted
            color: Theme.text
            maximumLength: 40
            selectByMouse: true
            background: Rectangle { radius: Theme.radius; color: Theme.canvas; border.color: label.activeFocus ? Theme.accent : Theme.line }
            onAccepted: if (text.trim()) dialog.accept()
        }
        Option {
            id: ephemeral
            visible: dialog.profile
            Layout.fillWidth: true
            title: "Временный профиль"
            detail: "Данные сайтов хранятся в памяти. Вкладки и история не попадут в файл сессии."
            onToggled: value => checked = value
        }
    }
    footer: RowLayout {
        spacing: 8
        Item { Layout.fillWidth: true }
        ToolAction { text: "Отмена"; outlined: true; Layout.bottomMargin: 15; onClicked: dialog.reject() }
        ToolAction { text: "Создать"; primary: true; enabled: !!label.text.trim(); Layout.bottomMargin: 15; Layout.rightMargin: 15; onClicked: dialog.accept() }
    }
    onOpened: {
        label.clear()
        ephemeral.checked = false
        label.forceActiveFocus()
    }
    onAccepted: created(label.text.trim(), ephemeral.checked)
    Overlay.modal: Rectangle { color: "#990c0e11" }
}
