import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine
import "../styles"

Rectangle {
    id: bar
    required property var targetView
    signal closed()

    implicitWidth: 320
    implicitHeight: 38
    radius: Theme.radius
    color: Theme.surface
    border.color: findInput.activeFocus ? Theme.accent : Theme.line
    border.width: 1
    Behavior on border.color {
        enabled: Theme.animations
        ColorAnimation { duration: Theme.motionDuration }
    }

    property int activeMatch: 0
    property int numberOfMatches: 0
    property string lastQuery: ""

    function search(text, backward) {
        lastQuery = text
        if (!text) {
            targetView.findText("")
            activeMatch = 0
            numberOfMatches = 0
            return
        }
        const flags = backward ? WebEngineView.FindBackward : 0
        targetView.findText(text, flags)
    }

    function searchNext() {
        if (findInput.text) search(findInput.text, false)
    }

    function searchPrev() {
        if (findInput.text) search(findInput.text, true)
    }

    function openAndFocus() {
        visible = true
        findInput.forceActiveFocus()
        findInput.selectAll()
        if (findInput.text) search(findInput.text, false)
    }

    function dismiss() {
        visible = false
        targetView.findText("")
        activeMatch = 0
        numberOfMatches = 0
        closed()
        targetView.forceActiveFocus()
    }

    Connections {
        target: targetView
        function onFindTextFinished(result) {
            bar.activeMatch = result.activeMatch
            bar.numberOfMatches = result.numberOfMatches
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 6
        spacing: 6

        Icon {
            name: "search"
            width: 15; height: 15
            ink: Theme.muted
        }

        TextField {
            id: findInput
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 0
            background: null
            placeholderText: "Найти на странице"
            placeholderTextColor: Theme.muted
            color: Theme.text
            selectByMouse: true
            selectionColor: Theme.accentSurface
            font.family: Theme.family
            font.pixelSize: 13
            onTextChanged: bar.search(text, false)
            onAccepted: bar.searchNext()
            Keys.onEscapePressed: bar.dismiss()
            Keys.onReturnPressed: event => {
                if (event.modifiers & Qt.ShiftModifier) bar.searchPrev()
                else bar.searchNext()
            }
        }

        Text {
            visible: findInput.text !== ""
            text: bar.numberOfMatches > 0
                ? (bar.activeMatch + " из " + bar.numberOfMatches)
                : "Не найдено"
            color: bar.numberOfMatches > 0 ? Theme.muted : Theme.warn
            font.family: Theme.family
            font.pixelSize: 11
        }

        ToolAction {
            iconName: "left"
            tip: "Предыдущее совпадение · Shift+Enter"
            implicitWidth: 26
            implicitHeight: 26
            enabled: bar.numberOfMatches > 0
            onClicked: bar.searchPrev()
        }

        ToolAction {
            iconName: "right"
            tip: "Следующее совпадение · Enter"
            implicitWidth: 26
            implicitHeight: 26
            enabled: bar.numberOfMatches > 0
            onClicked: bar.searchNext()
        }

        ToolAction {
            iconName: "close"
            tip: "Закрыть поиск · Esc"
            implicitWidth: 26
            implicitHeight: 26
            onClicked: bar.dismiss()
        }
    }
}
