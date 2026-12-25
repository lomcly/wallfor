import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtWebEngine
import "../components"
import "../styles"

Dialog {
    id: inspector
    property var target: null
    modal: true
    width: Math.min(1080, parent.width - 32)
    height: Math.min(730, parent.height - 32)
    anchors.centerIn: parent
    padding: 9
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    onClosed: target = null

    background: Rectangle { radius: 7; color: Theme.surface; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#990c0e11" }

    contentItem: ColumnLayout {
        spacing: 6
        RowLayout {
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                text: "DevTools · откройте Network и выберите запрос"
                color: Theme.text
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            ToolAction {
                text: "Обновить вкладку"
                tip: "Обновляет страницу, чтобы записать новые запросы"
                outlined: true
                enabled: !!inspector.target
                onClicked: inspector.target.reload()
            }
            ToolAction { iconName: "close"; tip: "Закрыть DevTools"; onClicked: inspector.close() }
        }
        Loader {
            Layout.fillWidth: true
            Layout.fillHeight: true
            active: inspector.opened && !!inspector.target
            sourceComponent: WebEngineView {
                inspectedView: inspector.target
                profile: WebEngineProfile { offTheRecord: true }
            }
        }
    }
}
