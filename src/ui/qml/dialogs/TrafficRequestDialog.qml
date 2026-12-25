import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: detail
    property var request: null
    property bool inspectorAvailable: false
    signal inspect()
    modal: true
    anchors.centerIn: parent
    width: Math.min(620, parent.width - 30)
    height: Math.min(510, parent.height - 30)
    padding: 14
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent
    onClosed: request = null

    background: Rectangle { radius: 7; color: Theme.surface; border.color: Theme.line }
    Overlay.modal: Rectangle { color: "#990c0e11" }

    contentItem: ColumnLayout {
        spacing: 9

        Label {
            text: "Детали запроса"
            color: Theme.text
            font.pixelSize: 17
            font.weight: Font.DemiBold
        }
        Label {
            Layout.fillWidth: true
            text: detail.request ? detail.request.method + "  " + detail.request.destination + detail.request.path : ""
            textFormat: Text.PlainText
            wrapMode: Text.WrapAnywhere
            font.family: Theme.mono
            font.pixelSize: 12
            color: Theme.accent
        }
        Label {
            Layout.fillWidth: true
            text: detail.request ? detail.request.time + " · " + detail.request.profile : ""
            textFormat: Text.PlainText
            color: Theme.muted
            elide: Text.ElideRight
        }

        Label {
            Layout.fillWidth: true
            text: detail.request && detail.request.ip
                ? "IP в адресе запроса · " + detail.request.ip
                : "Remote Address и ответ сервера доступны в Network DevTools."
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            color: Theme.secondary
            font.pixelSize: 12
        }

        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
        Label { text: "Заголовки запроса"; color: Theme.text; font.weight: Font.DemiBold }

        ListView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 1
            model: detail.request ? detail.request.headers : []
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: RowLayout {
                id: header
                required property var modelData
                width: ListView.view.width - 12
                spacing: 8

                Label {
                    Layout.preferredWidth: parent.width * 0.39
                    text: header.modelData.name
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.secondary
                    font.family: Theme.mono
                    font.pixelSize: 11
                }
                Label {
                    Layout.fillWidth: true
                    text: header.modelData.value
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    color: Theme.text
                    font.family: Theme.mono
                    font.pixelSize: 11
                }
            }
        }
        Label {
            Layout.fillWidth: true
            text: detail.request && detail.request.headers.length
                ? "Параметры URL, тело запроса и значения приватных заголовков скрыты."
                : "На этапе перехвата Chromium ещё не передал заголовки."
            wrapMode: Text.Wrap
            color: Theme.muted
            font.pixelSize: 11
        }
        RowLayout {
            Layout.alignment: Qt.AlignRight
            ToolAction {
                visible: detail.inspectorAvailable
                outlined: true
                text: "DevTools активной вкладки"
                onClicked: detail.inspect()
            }
            ToolAction { text: "Закрыть"; onClicked: detail.close() }
        }
    }
}
