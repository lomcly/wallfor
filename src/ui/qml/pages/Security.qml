import QtQuick.Controls
import QtQuick
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    id: page
    required property var app
    readonly property var report: core.audit.security || ({})
    spacing: 8

    SectionLabel { text: "Текущая вкладка" }
    DetailRow {
        Layout.fillWidth: true
        title: app.pageState === "https" ? "HTTPS · соединение зашифровано"
             : app.pageState === "http" ? "HTTP · соединение без шифрования"
             : app.pageState === "certificate" ? "Сертификат отклонён"
             : app.pageState === "loading" ? "Проверка соединения"
             : app.pageState === "error" ? "Ошибка соединения"
             : "Веб-страница не открыта"
        detail: app.profile ? app.profile.name + (app.profile.temporary ? " · профиль в памяти" : " · постоянный профиль") : ""
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 9
        SectionLabel { Layout.fillWidth: true; text: "Системный аудит" }
        ToolAction { iconName: "reload"; tip: "Обновить аудит"; enabled: !core.auditing; implicitHeight: 27; onClicked: core.refresh() }
    }
    Repeater {
        model: Qt.platform.os !== "linux" ? [
            {key: "Маршрут", value: app.routeLabel, tone: app.routeInk},
            {key: report.firewallLabel || "Firewall", value: report.firewallText || "Нет данных", tone: Theme.secondary},
            {key: report.platformLabel || "ОС", value: report.platformText || "Нет данных", tone: Theme.secondary}
        ] : [
            {key: "Маршрут", value: app.routeLabel, tone: app.routeInk},
            {key: "Firewalld", value: report.firewall === "running" ? "Служба активна" : report.firewall === "stopped" ? "Служба не запущена" : "Неизвестно",
                tone: report.firewall === "running" ? Theme.accent : report.firewall === "stopped" ? Theme.warn : Theme.muted},
            {key: "SELinux", value: report.selinux === "enforcing" ? "Enforcing" : report.selinux === "permissive" ? "Permissive" : report.selinux === "disabled" ? "Отключён" : "Неизвестно",
                tone: report.selinux === "enforcing" ? Theme.accent : report.selinux === "permissive" || report.selinux === "disabled" ? Theme.warn : Theme.muted}
        ]
        delegate: Item {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 29
            RowLayout {
                anchors.fill: parent
                Text { text: row.modelData.key; color: Theme.text; font.family: Theme.family; font.pixelSize: 12; Layout.preferredWidth: 76 }
                Text {
                    Layout.fillWidth: true
                    text: row.modelData.value
                    color: row.modelData.tone
                    font.family: Theme.family
                    font.pixelSize: 12
                    elide: Text.ElideRight
                    ToolTip.visible: statusHover.hovered && truncated
                    ToolTip.text: text
                    HoverHandler { id: statusHover }
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
        }
    }

    SectionLabel { text: "События сеанса"; Layout.topMargin: 13; Layout.bottomMargin: 2 }
    Text {
        visible: app.events.length === 0
        Layout.fillWidth: true
        color: Theme.muted
        font.family: Theme.family; font.pixelSize: 12
        text: "Событий безопасности пока нет"
        wrapMode: Text.Wrap
    }
    Repeater {
        model: app.events
        delegate: DetailRow {
            required property var modelData
            Layout.fillWidth: true
            tone: modelData.tone === "warn" ? Theme.warn : Theme.secondary
            title: modelData.title
            detail: modelData.time + (modelData.detail ? " · " + modelData.detail : "")
        }
    }
}
