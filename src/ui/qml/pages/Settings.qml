import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../components"
import "../styles"

ColumnLayout {
    required property var app
    spacing: 15
    ToolAction {
        Layout.fillWidth: true
        iconName: "lock"
        outlined: true
        text: "Разрешения сайтов"
        onClicked: app.openPanel("sitePermissions")
    }
    ToolAction {
        Layout.fillWidth: true
        iconName: "globe"
        outlined: true
        text: "Данные сайтов"
        onClicked: app.openPanel("siteData")
    }
    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: "Тема"
            color: Theme.text
            font.pixelSize: 13
        }
        ComboBox {
            id: themePicker
            Layout.preferredWidth: 148
            implicitHeight: 32
            leftPadding: 9
            rightPadding: 25
            background: Rectangle {
                radius: Theme.radius
                color: themePicker.down ? Theme.pressed : themePicker.hovered ? Theme.hover : Theme.canvas
                border.color: themePicker.activeFocus ? Theme.accent : Theme.line
            }
            contentItem: Text {
                text: themePicker.displayText
                color: Theme.text
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.family
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            indicator: Icon {
                name: "down"
                width: 15; height: 15
                x: themePicker.width - width - 8
                y: (themePicker.height - height) / 2
            }
            Accessible.name: "Тема Wallfor"
            model: [
                {label: "Графит", value: "graphite"},
                {label: "Светлая", value: "light"},
                {label: "Контрастная", value: "contrast"}
            ]
            textRole: "label"
            valueRole: "value"
            currentValue: core.appearance
            onActivated: core.appearance = currentValue
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: "Поисковая система"
            color: Theme.text
            font.pixelSize: 13
        }
        ComboBox {
            id: searchPicker
            Layout.preferredWidth: 148
            implicitHeight: 32
            leftPadding: 9
            rightPadding: 25
            background: Rectangle {
                radius: Theme.radius
                color: searchPicker.down ? Theme.pressed : searchPicker.hovered ? Theme.hover : Theme.canvas
                border.color: searchPicker.activeFocus ? Theme.accent : Theme.line
            }
            contentItem: Text {
                text: searchPicker.displayText
                color: Theme.text
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.family
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            indicator: Icon {
                name: "down"
                width: 15; height: 15
                x: searchPicker.width - width - 8
                y: (searchPicker.height - height) / 2
            }
            Accessible.name: "Поисковая система"
            model: [
                {label: "DuckDuckGo", value: "https://duckduckgo.com/?q="},
                {label: "Startpage", value: "https://www.startpage.com/sp/search?query="},
                {label: "Brave Search", value: "https://search.brave.com/search?q="},
                {label: "SearXNG", value: "https://searx.be/search?q="}
            ]
            textRole: "label"
            valueRole: "value"
            currentValue: {
                const cur = app.state.searchEngine || ""
                if (cur.includes("google") || cur.includes("yandex")) return "https://duckduckgo.com/?q="
                return cur || "https://duckduckgo.com/?q="
            }
            onActivated: app.setSetting("searchEngine", currentValue)
        }
    }
    Option {
        Layout.fillWidth: true
        title: "Плавные переходы"
        detail: "Короткие переходы при наведении, выборе и фокусе."
        checked: core.animations
        onToggled: value => core.animations = value
    }

    Option {
        Layout.fillWidth: true
        title: "Горизонтальные вкладки"
        detail: "Размещает вкладки под адресной строкой."
        checked: app.state.horizontalTabs
        onToggled: value => app.setTabPlacement(value)
    }
    Option {
        Layout.fillWidth: true
        title: "Сохранять историю"
        detail: "Хранит историю посещений постоянных профилей. Отключение очищает историю Wallfor."
        checked: app.state.rememberHistory
        onToggled: value => app.setHistory(value)
    }

    SectionLabel { text: "УРОВЕНЬ БЕЗОПАСНОСТИ TOR" }
    RowLayout {
        Layout.fillWidth: true
        Label {
            Layout.fillWidth: true
            text: "Режим защиты"
            color: Theme.text
            font.pixelSize: 13
        }
        ComboBox {
            id: securityPicker
            Layout.preferredWidth: 185
            implicitHeight: 32
            leftPadding: 9
            rightPadding: 25
            background: Rectangle {
                radius: Theme.radius
                color: securityPicker.down ? Theme.pressed : securityPicker.hovered ? Theme.hover : Theme.canvas
                border.color: securityPicker.activeFocus ? Theme.accent : Theme.line
            }
            contentItem: Text {
                text: securityPicker.displayText
                color: Theme.text
                verticalAlignment: Text.AlignVCenter
                font.family: Theme.family
                font.pixelSize: 13
                elide: Text.ElideRight
            }
            indicator: Icon {
                name: "down"
                width: 15; height: 15
                x: securityPicker.width - width - 8
                y: (securityPicker.height - height) / 2
            }
            Accessible.name: "Уровень безопасности"
            model: [
                {label: "Стандартный", value: "standard"},
                {label: "Безопасный (Средний)", value: "safer"},
                {label: "Наивысший (Полный)", value: "safest"}
            ]
            textRole: "label"
            valueRole: "value"
            currentValue: app.state.securityLevel || "safer"
            onActivated: {
                app.setSetting("securityLevel", currentValue)
                app.reloadActiveTabs()
            }
        }
    }
    Text {
        Layout.fillWidth: true
        text: (app.state.securityLevel === "safest"
            ? "Наивысший: JavaScript отключён на всех сайтах. Cookies только в оперативной памяти. Canvas и WebGL заблокированы."
            : (app.state.securityLevel === "standard"
                ? "Стандартный: Все функции сайтов включены. Активна защита Tor и маскировка отпечатков."
                : "Безопасный (Средний): Чтение Canvas и WebGL отключено. Блокируются трекеры и сторонние cookies."))
        color: app.state.securityLevel === "safest" ? Theme.warn : Theme.secondary
        font.family: Theme.family
        font.pixelSize: 11
        wrapMode: Text.Wrap
    }

    SectionLabel { text: "ЗАГРУЗКИ" }
    DetailRow {
        Layout.fillWidth: true
        iconName: "download"
        title: "Папка загрузок"
        detail: app.state.downloadDirectory || core.defaultDownloadDirectory()
    }
    ToolAction {
        Layout.fillWidth: true
        iconName: "download"
        outlined: true
        text: "Выбрать папку для загрузок…"
        onClicked: app.chooseDownloadFolder()
    }
    Option {
        Layout.fillWidth: true
        title: "Всегда спрашивать место сохранения"
        detail: "Открывать диалог выбора папки и имени перед каждым скачиванием."
        checked: !!app.state.askDownloadPath
        onToggled: value => app.setSetting("askDownloadPath", value)
    }

    DetailRow {
        Layout.fillWidth: true; iconName: "history"; title: "Восстановление сессии"
        detail: "Постоянные пространства сохраняют вкладки и раскладку. Временные пространства открываются с пустой вкладкой."
    }
    ToolAction { Layout.fillWidth: true; iconName: "history"; outlined: true; text: "Вернуть закрытую вкладку"; onClicked: app.restoreTab() }
    ToolAction { Layout.fillWidth: true; iconName: "tor"; outlined: true; text: "Tor Browser"; onClicked: app.togglePanel("tor") }
}
