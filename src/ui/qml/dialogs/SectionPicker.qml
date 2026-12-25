import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: picker
    required property var app
    readonly property var matches: app.sections.filter(section => !section.contextual &&
        (section.label + " " + section.keywords).toLowerCase().includes(search.text.trim().toLowerCase()))
    modal: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    width: Math.min(425, parent.width - 32)
    anchors.centerIn: parent
    padding: 10

    background: Rectangle { radius: 6; color: Theme.surface; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#990c0e11" }
    onOpened: {
        search.clear()
        choices.currentIndex = 0
        search.forceActiveFocus()
    }

    function choose(index) {
        const section = matches[index]
        if (!section) return
        close()
        app.openPanel(section.id)
    }

    contentItem: ColumnLayout {
        spacing: 6
        TextField {
            id: search
            Layout.fillWidth: true
            implicitHeight: 37
            leftPadding: 9
            placeholderText: "Перейти в раздел…"
            placeholderTextColor: Theme.muted
            color: Theme.text
            background: Rectangle { color: Theme.canvas; radius: Theme.radius; border.color: Theme.line }
            onTextChanged: choices.currentIndex = picker.matches.length ? 0 : -1
            onAccepted: picker.choose(choices.currentIndex)
            Keys.onDownPressed: if (choices.currentIndex + 1 < choices.count) choices.currentIndex++
            Keys.onUpPressed: if (choices.currentIndex > 0) choices.currentIndex--
        }

        ListView {
            id: choices
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(315, contentHeight)
            clip: true
            model: picker.matches
            spacing: 2
            delegate: SectionRow {
                required property var modelData
                required property int index
                width: choices.width
                text: modelData.label
                iconName: modelData.icon
                selected: choices.currentIndex === index
                shortcutHint: modelData.id === picker.app.panel ? "Открыт" : ""
                onClicked: picker.choose(index)
            }
        }

        Text {
            visible: choices.count === 0
            Layout.margins: 8
            text: "Раздел не найден"
            color: Theme.muted
            font.family: Theme.family
            font.pixelSize: 12
        }
    }
}
