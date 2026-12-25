import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Popup {
    id: popup
    required property var app
    required property var browserDeck
    required property var opener
    required property string tabId
    required property var webProfile
    required property var settingsPolicy
    property int requestedWidth: 0
    property int requestedHeight: 0
    property alias web: page

    anchors.centerIn: parent
    width: Math.min(parent.width - 24, requestedWidth > 0 ? Math.max(420, requestedWidth) : 780)
    height: Math.min(parent.height - 24, requestedHeight > 0 ? Math.max(300, requestedHeight + 40) : 670)
    modal: true
    focus: true
    padding: 1
    closePolicy: Popup.CloseOnEscape

    Shortcut {
        sequence: "Escape"
        enabled: popup.visible && popup.browserDeck.popups[popup.browserDeck.popups.length - 1] === popup
                 && !popup.app.credential && !popup.app.waitingDownload && !popup.app.siteControls.pending && !actions.opened
        onActivated: popup.close()
    }

    onOpened: page.forceActiveFocus()
    onAboutToHide: app.cancelCredential(page)
    background: Rectangle { radius: 7; color: Theme.shell; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#880c0e11" }

    contentItem: ColumnLayout {
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 10
            Layout.rightMargin: 5
            Layout.preferredHeight: 40
            spacing: 7
            TapHandler { acceptedButtons: Qt.RightButton; onTapped: actions.popup() }
            Menu {
                id: actions
                width: 244
                padding: 4
                background: Rectangle { radius: Theme.radius; color: Theme.surface; border.color: Theme.line }
                ContextAction { text: "Обновить окно"; enabled: page.isWeb; onTriggered: page.reload() }
                MenuSeparator {}
                ContextAction { text: "Закрыть окно"; onTriggered: popup.close() }
                ContextAction {
                    text: "Закрыть все всплывающие окна"
                    onTriggered: popup.browserDeck.closePopups("")
                }
            }
            Icon {
                name: page.hasCertificateError ? "warning" : page.url.toString().startsWith("https:") ? "lock" : "globe"
                ink: page.hasCertificateError ? Theme.warn : Theme.secondary
                width: 15
                height: 15
            }
            TextField {
                Layout.fillWidth: true
                readOnly: true
                selectByMouse: true
                text: core.origin(page.url)
                placeholderText: "Новое окно"
                placeholderTextColor: Theme.muted
                font.pixelSize: 13
                color: Theme.text
                padding: 0
                background: null
            }
            ToolAction {
                iconName: "reload"
                tip: "Обновить"
                enabled: page.isWeb
                onClicked: page.reload()
            }
            ToolAction { iconName: "more"; tip: "Действия с окном"; onClicked: actions.popup() }
            ToolAction { iconName: "close"; tip: "Закрыть окно"; onClicked: popup.close() }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
        Label {
            visible: page.failure !== ""
            Layout.fillWidth: true
            Layout.margins: 7
            color: Theme.warn
            text: page.failure
            wrapMode: Text.Wrap
        }
        ChromiumView {
            id: page
            Layout.fillWidth: true
            Layout.fillHeight: true
            app: popup.app
            tabId: popup.tabId
            profile: popup.webProfile
            policy: popup.app.profileById(popup.settingsPolicy.id)
            persistNavigation: false
            onCloseRequested: popup.close()
        }
    }
}
