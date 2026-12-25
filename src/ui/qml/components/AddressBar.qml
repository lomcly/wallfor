import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../styles"

Rectangle {
    id: bar
    property string address: ""
    property string securityIcon: "search"
    property color securityInk: Theme.muted
    property string securityText: ""
    property bool siteAvailable: false
    property bool bookmarked: false
    signal siteSettingsRequested()
    signal bookmarkToggled()
    signal submitted(string text)
    function focusAddress() { field.forceActiveFocus(); field.selectAll() }

    radius: Theme.radiusLarge
    color: field.activeFocus ? Theme.surface : Theme.raised
    border.color: field.activeFocus ? Theme.accent : barHover.hovered ? Qt.rgba(255,255,255,0.18) : Theme.line
    border.width: field.activeFocus ? 1.5 : 1
    Behavior on color {
        enabled: Theme.animations
        ColorAnimation { duration: Theme.motionDuration }
    }
    Behavior on border.color {
        enabled: Theme.animations
        ColorAnimation { duration: Theme.motionDuration }
    }
    implicitHeight: 36

    HoverHandler { id: barHover }

    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: Theme.radiusLarge + 2
        color: "transparent"
        border.color: field.activeFocus ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.28) : "transparent"
        border.width: 2
        z: -1
        Behavior on border.color {
            enabled: Theme.animations
            ColorAnimation { duration: Theme.motionDuration }
        }
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 8
        spacing: 7
        ToolAction {
            visible: bar.siteAvailable
            iconName: bar.securityIcon
            ink: bar.securityInk
            tip: "Разрешения и данные сайта"
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            onClicked: bar.siteSettingsRequested()
        }
        Icon {
            visible: !bar.siteAvailable
            name: bar.securityIcon
            ink: bar.securityInk
            width: 15; height: 15
            Layout.leftMargin: 4
        }
        TextField {
            id: field
            Layout.fillWidth: true
            Layout.fillHeight: true
            leftPadding: 4
            rightPadding: 4
            background: null
            text: bar.address
            placeholderText: "Поиск или веб-адрес"
            placeholderTextColor: Theme.muted
            color: Theme.text
            selectByMouse: true
            selectionColor: Theme.accentSurface
            font.family: Theme.family
            font.pixelSize: 13
            font.weight: Font.Medium
            cursorDelegate: Rectangle {
                width: 2
                color: Theme.accent
                visible: field.activeFocus
            }
            onAccepted: bar.submitted(text)
            onActiveFocusChanged: if (!activeFocus) text = Qt.binding(() => bar.address)
            Keys.onEscapePressed: {
                text = bar.address
                focus = false
            }
        }
        Text {
            visible: !field.activeFocus && bar.width > 500 && bar.address === ""
            color: Theme.muted
            text: bar.securityText || "Ctrl+L"
            font.family: Theme.mono
            font.pixelSize: 10
            Layout.rightMargin: 4
        }
        ToolAction {
            visible: bar.siteAvailable
            iconName: bar.bookmarked ? "starFilled" : "star"
            ink: bar.bookmarked ? Theme.accent : Theme.muted
            tip: bar.bookmarked ? "В закладках" : "Добавить в закладки"
            Layout.preferredWidth: 28
            Layout.preferredHeight: 28
            onClicked: bar.bookmarkToggled()
        }
    }
}
