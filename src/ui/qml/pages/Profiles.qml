import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../components"
import "../styles"

ColumnLayout {
    required property var app
    spacing: 8
    SectionLabel { text: "ПРОФИЛЬ ПРОСТРАНСТВА" }
    Repeater {
        model: app.state.profiles || []
        delegate: ColumnLayout {
            required property var modelData
            Layout.fillWidth: true
            spacing: 5
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                SectionRow {
                    Layout.fillWidth: true
                    iconName: modelData.proxy ? "network" : "profile"
                    text: modelData.name
                    selected: app.profile && app.profile.id === modelData.id
                    enabled: !core.isolatedProfileId
                    onClicked: app.useProfile(modelData.id)
                }
                ToolAction {
                    iconName: "settings"
                    tip: "Отпечаток Chromium, языки и прокси"
                    visible: !core.isolatedProfileId && !modelData.torRoute
                    onClicked: app.editBrowserProfile(modelData.id)
                }
            }
            Text {
                Layout.fillWidth: true
                Layout.leftMargin: 12
                text: (modelData.temporary ? "Временный" : "Постоянный") +
                      (modelData.proxy ? " · " + modelData.proxy : " · системный маршрут")
                color: Theme.muted
                font.family: Theme.family; font.pixelSize: 11
                wrapMode: Text.Wrap
            }
        }
    }
    ToolAction { visible: !core.isolatedProfileId && !core.x11Host; Layout.fillWidth: true; iconName: "plus"; outlined: true; text: "Создать профиль"; onClicked: app.createProfileDialog() }
    ToolAction {
        visible: app.profile && app.profile.temporary
        Layout.fillWidth: true
        iconName: "close"
        outlined: true
        text: "Завершить временный сеанс"
        onClicked: app.resetTemporarySession()
    }
    ToolAction { Layout.fillWidth: true; iconName: "fingerprint"; outlined: true; text: "Настройки отпечатка"; onClicked: app.togglePanel("privacy") }
}
