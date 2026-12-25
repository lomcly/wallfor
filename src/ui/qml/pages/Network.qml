import QtQuick
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    required property var app
    readonly property var snapshot: core.audit.network || ({})
    spacing: 8

    DetailRow { Layout.fillWidth: true; iconName: "network"; title: Qt.platform.os === "linux" ? "NetworkManager" : "Сетевой стек"; detail: snapshot.networkManager || "Статус неизвестен" }
    DetailRow {
        Layout.fillWidth: true; iconName: "globe"; title: "Системные DNS"
        detail: !snapshot.dns ? "Нет данных" : snapshot.dns.length ? snapshot.dns.join("\n") : "Список пуст"
    }
    Repeater {
        model: [{version: "IPv4", routes: snapshot.routes4}, {version: "IPv6", routes: snapshot.routes6}]
        delegate: DetailRow {
            required property var modelData
            Layout.fillWidth: true
            iconName: "arrow"
            title: "Маршрут по умолчанию · " + modelData.version
            detail: !modelData.routes ? "Нет данных" : modelData.routes.length
                    ? modelData.routes.map(route => [route.dev, route.gateway].filter(Boolean).join(" → ")).join("\n")
                    : "Маршрут отсутствует"
        }
    }
    SectionLabel { text: "ИНТЕРФЕЙСЫ"; Layout.topMargin: 9 }
    Repeater {
        model: snapshot.interfaces || []
        delegate: DetailRow {
            required property var modelData
            Layout.fillWidth: true
            iconName: "network"
            title: modelData.ifname
            detail: [modelData.operstate].concat((modelData.addr_info || []).map(address => address.local + (address.prefixlen == null ? "" : "/" + address.prefixlen))).join("\n")
        }
    }
    ToolAction { Layout.fillWidth: true; iconName: "reload"; outlined: true; text: "Обновить данные"; enabled: !core.auditing; onClicked: core.refresh() }
    ToolAction { Layout.fillWidth: true; iconName: "activity"; outlined: true; text: "Диагностика"; onClicked: app.togglePanel("diagnostics") }
}
