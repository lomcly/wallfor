import QtQuick
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    spacing: 8
    DetailRow {
        Layout.fillWidth: true; iconName: "activity"; title: "Локальная диагностика"
        detail: "Читает интерфейсы, DNS, маршруты IPv4/IPv6 и доступные параметры защиты ОС. Внешние проверки утечек не выполняются."
    }
    Text {
        Layout.fillWidth: true; color: Theme.muted; wrapMode: Text.Wrap; font.family: Theme.family; font.pixelSize: 12
        text: core.auditing ? "Идёт проверка…" : !core.audit.network ? "Данные ожидаются" :
              core.audit.network.errors.length === 0 ? "Команды сети завершились успешно" : "Ошибки при чтении сети"
    }
    Repeater {
        model: core.audit.network ? core.audit.network.errors : []
        delegate: DetailRow {
            required property string modelData
            Layout.fillWidth: true; iconName: "warning"; title: "Системная команда"; detail: modelData; tone: Theme.warn
        }
    }
    ToolAction { Layout.fillWidth: true; outlined: true; iconName: "reload"; text: "Повторить проверку"; enabled: !core.auditing; onClicked: core.refresh() }
}
