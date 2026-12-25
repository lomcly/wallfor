import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../pages"
import "../styles"

Rectangle {
    id: panel
    required property var app
    readonly property var section: app.sections.find(item => item.id === app.panel)
    implicitWidth: 305
    color: Theme.shell
    Rectangle { width: 1; height: parent.height; color: Theme.line }
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 16
            Layout.rightMargin: 11
            Layout.preferredHeight: 45
            Text {
                Layout.fillWidth: true
                text: panel.section ? panel.section.label : ""
                color: Theme.text
                font.family: Theme.family
                font.pixelSize: 14
                font.weight: Font.DemiBold
            }
            ToolAction { iconName: "close"; tip: "Закрыть панель"; onClicked: app.panel = "" }
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.line }
        Loader {
            active: app.panel === "traffic"
            visible: active
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: Traffic { app: panel.app }
        }
        ScrollView {
            visible: app.panel !== "traffic"
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: availableWidth
            leftPadding: 13; rightPadding: 13; topPadding: 14; bottomPadding: 14
            clip: true
            Loader {
                width: parent.width
                sourceComponent: ({
                    site: site, sitePermissions: sitePermissions, siteData: siteData,
                    security: security, network: network, profiles: profiles, privacy: privacy, settings: settings,
                    bookmarks: bookmarks, downloads: downloads, history: history, tor: tor, diagnostics: diagnostics
                })[panel.app.panel] || null

            }
        }
    }
    Component { id: security; Security { app: panel.app } }
    Component { id: network; Network { app: panel.app } }
    Component { id: profiles; Profiles { app: panel.app } }
    Component { id: privacy; Privacy { app: panel.app } }
    Component { id: settings; Settings { app: panel.app } }
    Component { id: site; SiteSettings { app: panel.app } }
    Component { id: siteData; SiteData { app: panel.app } }
    Component {
        id: sitePermissions
        ColumnLayout {
            spacing: 11
            DetailRow {
                Layout.fillWidth: true
                iconName: "profile"
                title: panel.app.profile?.name || "Chromium"
                detail: "Правила по умолчанию для этого профиля. У отдельного сайта может быть своё правило."
            }
            SitePermissionRows { Layout.fillWidth: true; app: panel.app }
        }
    }

    Component { id: tor; TorView { app: panel.app } }
    Component { id: diagnostics; Diagnostics {} }
    Component {
        id: history
        ColumnLayout {
            spacing: 7
            Text {
                Layout.fillWidth: true
                visible: !app.workspace || app.workspace.history.length === 0
                text: app.profile && app.profile.temporary ? "История доступна только до закрытия временной сессии."
                      : app.state.rememberHistory ? "История посещений этого пространства пуста." : "Сохранение истории отключено."
                color: Theme.muted; wrapMode: Text.Wrap; font.family: Theme.family; font.pixelSize: 12
            }
            ToolAction {
                visible: app.workspace && app.workspace.history.length > 0
                Layout.fillWidth: true; outlined: true; text: "Очистить историю"
                onClicked: app.confirmClearHistory()
            }
            Repeater {
                model: app.workspace ? app.workspace.history : []
                delegate: ToolAction {
                    required property var modelData
                    Layout.fillWidth: true; leading: true; iconName: "globe"
                    text: modelData.title.length > 27 ? modelData.title.slice(0, 26) + "…" : modelData.title
                    tip: modelData.url
                    onClicked: app.newTab(modelData.url)
                }
            }
        }
    }
    Component {
        id: bookmarks
        ColumnLayout {
            spacing: 8
            property string query: ""

            readonly property var list: (app.state.bookmarks || []).filter(item => {
                if (!query) return true
                const needle = query.toLowerCase()
                return (item.title + " " + item.url).toLowerCase().includes(needle)
            })

            TextField {
                id: bookmarkFilter
                Layout.fillWidth: true
                implicitHeight: 32
                padding: 6
                placeholderText: "Поиск по закладкам..."
                placeholderTextColor: Theme.muted
                color: Theme.text
                font.family: Theme.family
                font.pixelSize: 12
                background: Rectangle {
                    radius: Theme.radius
                    color: Theme.canvas
                    border.color: bookmarkFilter.activeFocus ? Theme.accent : Theme.line
                }
                onTextChanged: parent.query = text.trim()
            }

            Text {
                Layout.fillWidth: true
                visible: parent.list.length === 0
                text: parent.query
                    ? "Ничего не найдено."
                    : "Закладок пока нет. Нажмите звёздочку в адресной строке, чтобы добавить текущую страницу."
                color: Theme.muted; wrapMode: Text.Wrap; font.family: Theme.family; font.pixelSize: 12
            }

            Repeater {
                model: parent.list
                delegate: Rectangle {
                    id: bmRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 36
                    radius: Theme.radius
                    color: bmHover.hovered ? Theme.hover : "transparent"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 6; anchors.rightMargin: 4
                        spacing: 6
                        Icon { name: "bookmarkFilled"; width: 14; height: 14; ink: Theme.accent }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: bmRow.modelData.title
                                color: Theme.text
                                font.family: Theme.family
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: bmRow.modelData.url
                                color: Theme.muted
                                font.family: Theme.family
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                        }
                        ToolAction {
                            iconName: "close"
                            tip: "Удалить закладку"
                            implicitWidth: 22
                            implicitHeight: 22
                            onClicked: app.removeBookmark(bmRow.modelData.id)
                        }
                    }
                    HoverHandler { id: bmHover }
                    TapHandler { onTapped: app.newTab(bmRow.modelData.url) }
                }
            }
        }
    }
    Component {
        id: downloads
        ColumnLayout {
            spacing: 7
            Text {
                Layout.fillWidth: true
                visible: app.downloadList.length === 0
                text: "Загрузок в этом сеансе пока нет."
                color: Theme.muted; font.family: Theme.family; font.pixelSize: 12
            }
            Repeater {
                model: app.downloadList
                delegate: ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    DetailRow {
                        Layout.fillWidth: true
                        title: modelData.name
                        iconName: "download"
                        detail: modelData.status
                    }
                    ToolAction {
                        visible: modelData.status === "Завершена"
                        Layout.fillWidth: true; outlined: true; text: "Показать папку"
                        onClicked: core.openDownloadFolder(modelData.directory)
                    }
                }
            }
        }
    }
}
