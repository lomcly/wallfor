import QtQuick
import QtQuick.Layouts
import "../components"
import "../styles"
import "../browser/BrowserFingerprint.js" as Fingerprint

ColumnLayout {
    required property var app
    spacing: 15
    DetailRow {
        Layout.fillWidth: true
        iconName: "profile"
        title: app.profile ? app.profile.name : ""
        detail: "Настройки действуют в Chromium для этого профиля."
    }
    Option {
        Layout.fillWidth: true
        title: "Подтверждать ввод"
        detail: "Диалог для распознанных полей логина и пароля на основной странице. Для активации текущие вкладки перезагрузятся."
        checked: app.profile && app.profile.credentialGuard
        onToggled: value => app.setProfileOption("credentialGuard", value, true)
    }
    SectionLabel { text: "ОТПЕЧАТОК CHROMIUM" }
    DetailRow {
        Layout.fillWidth: true
        iconName: "fingerprint"
        title: Fingerprint.preset(app.profile?.fingerprintPreset)?.label || "Ручные параметры"
        detail: "Шаблон задаёт User-Agent и Client Hints для этого профиля."
    }
    ToolAction {
        Layout.fillWidth: true
        visible: !!app.profile && !app.profile.torRoute && !core.isolatedProfileId && !core.x11Host
        iconName: "fingerprint"
        outlined: true
        text: "Настроить отпечаток"
        onClicked: app.editBrowserProfile(app.profile.id)
    }
    Option {
        Layout.fillWidth: true
        title: "Разрешать чтение Canvas"
        detail: "Влияет на экспорт и анализ изображений сайтами, капчи и антибот-проверки."
        checked: app.profile ? app.profile.canvasAllowed !== false : true
        onToggled: value => app.setProfileOption("canvasAllowed", value, true)
    }
    Option {
        Layout.fillWidth: true
        title: "Разрешать WebGL"
        detail: "Доступ сайтов к 3D-графике, картам и параметрам GPU."
        checked: app.profile ? app.profile.webglAllowed !== false : true
        onToggled: value => app.setProfileOption("webglAllowed", value, true)
    }
    Option {
        Layout.fillWidth: true
        title: "Только публичные адреса WebRTC"
        detail: "Ограничивает доступ WebRTC к локальным IP-адресам."
        checked: app.profile && app.profile.publicWebrtc
        onToggled: value => app.setProfileOption("publicWebrtc", value, true)
    }
    DetailRow {
        Layout.fillWidth: true; iconName: "tor"; title: "Tor Browser"
        detail: "Параметры отпечатка Chromium применяются только в Wallfor."
    }
    ToolAction { Layout.fillWidth: true; iconName: "external"; outlined: true; text: "Открыть панель Tor"; onClicked: app.togglePanel("tor") }
}
