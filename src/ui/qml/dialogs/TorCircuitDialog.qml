import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

Dialog {
    id: dialog
    property var activeBrowser: null
    modal: true
    width: Math.min(520, parent.width - 24)
    height: Math.min(590, parent.height - 24)
    anchors.centerIn: parent
    padding: 0
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside | Popup.CloseOnPressOutsideParent

    background: Rectangle {
        radius: Theme.radiusLarge
        color: Theme.surface
        border.color: Theme.line
        border.width: 1
        clip: true
    }
    Overlay.modal: Rectangle { color: "#aa0c0e12" }

    property var circuitData: ({})
    property bool loading: false

    function refreshCircuit() {
        loading = true
        circuitData = core.torCircuitInfo()
        loading = false
    }

    onOpened: refreshCircuit()

    contentItem: ColumnLayout {
        spacing: 0

        // Header
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            color: Theme.shell

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 12
                spacing: 10

                Icon {
                    name: "tor"
                    ink: Theme.accent
                    width: 20; height: 20
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text {
                        text: "Цепочка Tor для этого сайта"
                        color: Theme.text
                        font.family: Theme.family
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: "Слои шифрования и маршрут сетевых узлов"
                        color: Theme.muted
                        font.family: Theme.family
                        font.pixelSize: 11
                    }
                }
                ToolAction {
                    iconName: "close"
                    tip: "Закрыть"
                    implicitWidth: 30
                    implicitHeight: 30
                    onClicked: dialog.close()
                }
            }
            Rectangle {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.line
            }
        }

        // Circuit Flow List
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            leftPadding: 16; rightPadding: 16; topPadding: 14; bottomPadding: 14

            ColumnLayout {
                width: parent.width
                spacing: 0

                // 1. Local Browser
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: Theme.radius
                    color: Theme.raised
                    border.color: Theme.line
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: 10

                        Icon { name: "terminal"; width: 16; height: 16; ink: Theme.secondary }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Этот браузер (Wallfor)"
                                color: Theme.text
                                font.family: Theme.family
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Ваш компьютер · прямой сетевой выход надёжно закрыт"
                                color: Theme.muted
                                font.family: Theme.family
                                font.pixelSize: 11
                            }
                        }
                    }
                }

                // Connector
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 18
                    Rectangle {
                        anchors.centerIn: parent
                        width: 2; height: 12
                        color: Theme.muted
                    }
                }

                // 2. Tor Circuit Hops
                Repeater {
                    model: dialog.circuitData.hops || []
                    delegate: ColumnLayout {
                        id: hopItem
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        spacing: 0

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 52
                            radius: Theme.radius
                            color: Theme.raised
                            border.color: hopItem.modelData.isBridge ? Theme.accent : Theme.line
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                spacing: 10

                                Icon {
                                    name: hopItem.modelData.isBridge ? "shield" : (hopItem.index === (dialog.circuitData.hops.length - 1) ? "globe" : "network")
                                    width: 16; height: 16
                                    ink: hopItem.modelData.isBridge ? Theme.accent : Theme.secondary
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    RowLayout {
                                        spacing: 6
                                        Text {
                                            text: hopItem.modelData.role
                                            color: hopItem.modelData.isBridge ? Theme.accent : Theme.text
                                            font.family: Theme.family
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                        }
                                        Text {
                                            text: "· " + hopItem.modelData.name
                                            color: Theme.secondary
                                            font.family: Theme.family
                                            font.pixelSize: 11
                                        }
                                        Text {
                                            visible: !!hopItem.modelData.ip && hopItem.modelData.ip !== "Мост защищён" && hopItem.modelData.ip !== "Защищён"
                                            text: "(" + hopItem.modelData.ip + ")"
                                            color: Theme.accent
                                            font.family: Theme.mono
                                            font.pixelSize: 10
                                        }
                                    }
                                    Text {
                                        text: hopItem.modelData.details
                                        color: Theme.muted
                                        font.family: Theme.family
                                        font.pixelSize: 11
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        // Connector between hops
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 18
                            Rectangle {
                                anchors.centerIn: parent
                                width: 2; height: 12
                                color: Theme.muted
                            }
                        }
                    }
                }

                // 3. Destination Website
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    radius: Theme.radius
                    color: Theme.raised
                    border.color: Theme.line
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: 10

                        Icon { name: "lock"; width: 16; height: 16; ink: Theme.accent }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: "Целевой веб-сайт"
                                color: Theme.text
                                font.family: Theme.family
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: dialog.activeBrowser && dialog.activeBrowser.isWeb
                                    ? (core.host(dialog.activeBrowser.url) + " · видит только выходной узел Tor")
                                    : "Открытая веб-страница"
                                color: Theme.muted
                                font.family: Theme.family
                                font.pixelSize: 11
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }
                }
            }
        }

        // Footer with actions
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 52
            color: Theme.shell

            Rectangle {
                anchors.top: parent.top
                width: parent.width
                height: 1
                color: Theme.line
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 10

                ToolAction {
                    Layout.fillWidth: true
                    iconName: "reload"
                    outlined: true
                    text: "Новая цепочка для этого сайта"
                    tip: "Сменить цепочку узлов Tor и получить новый IP (SIGNAL NEWNYM)"
                    onClicked: {
                        if (core.resetTorCircuit()) {
                            dialog.refreshCircuit()
                            if (dialog.activeBrowser && dialog.activeBrowser.isWeb)
                                dialog.activeBrowser.reload()
                        }
                    }
                }

                ToolAction {
                    text: "Закрыть"
                    outlined: true
                    implicitWidth: 80
                    onClicked: dialog.close()
                }
            }
        }
    }
}
