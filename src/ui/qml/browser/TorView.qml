import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    id: page
    required property var app
    property string detected: ""
    readonly property string launcher: app.state.torLauncher || detected
    spacing: 10
    Component.onCompleted: detected = core.discoverTor()
    DetailRow {
        Layout.fillWidth: true; iconName: "tor"; title: "Официальный Tor Browser"
        detail: "Открывается в отдельном окне. Состояние цепочки и подключения отображается в Tor Browser."
    }
    DetailRow {
        Layout.fillWidth: true; iconName: "shield"; title: "Максимальный уровень Safest"
        detail: "В окне Tor Browser откройте Настройки → Приватность и защита → Уровень безопасности. Wallfor запускает установленный браузер с его текущими настройками."
    }
    DetailRow {
        Layout.fillWidth: true; iconName: "terminal"; title: "Системная служба tor"; visible: Qt.platform.os === "linux"
        detail: core.audit.torDaemon === "active" ? "Активна" : core.audit.torDaemon === "inactive" ? "Неактивна"
              : core.audit.torDaemon === "missing" ? "Служба не найдена" : "Статус неизвестен"
    }
    SectionLabel { text: app.state.torLauncher ? "Выбранный лаунчер" : launcher ? "Найденный лаунчер" : "Лаунчер" }
    Text {
        Layout.fillWidth: true
        text: page.launcher || "Лаунчер не найден в стандартных каталогах."
        color: Theme.muted; wrapMode: Text.WrapAnywhere; font.family: Theme.family; font.pixelSize: 11
    }
    ToolAction { Layout.fillWidth: true; outlined: true; iconName: "search"; text: "Выбрать лаунчер"; onClicked: picker.open() }
    ToolAction {
        visible: !!app.state.torLauncher
        Layout.fillWidth: true; text: "Определять автоматически"
        onClicked: { page.app.setSetting("torLauncher", ""); page.detected = core.discoverTor() }
    }
    ToolAction {
        Layout.fillWidth: true; primary: true; iconName: "external"; text: "Запустить Tor Browser"
        enabled: !!page.launcher
        onClicked: core.launchTor(page.launcher)
    }
    Text {
        Layout.fillWidth: true
        visible: text !== ""
        text: core.torStatus
        color: Theme.secondary; wrapMode: Text.Wrap; font.family: Theme.family; font.pixelSize: 12
    }
    FileDialog {
        id: picker
        title: "Выберите лаунчер Tor Browser"
        nameFilters: Qt.platform.os === "windows" ? ["Tor Browser (firefox.exe)"] : Qt.platform.os === "osx" ? ["Tor Browser (firefox)"] : ["Tor Browser (start-tor-browser.desktop)"]
        onAccepted: page.app.setSetting("torLauncher", core.localPath(selectedFile))
    }
}
