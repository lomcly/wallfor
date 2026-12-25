import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    id: siteList
    required property var app
    readonly property var origins: {
        const profile = app.profile
        if (!profile) return []
        const known = new Set(Object.keys(profile.sitePermissions || {}))
        for (const space of app.state.workspaces || []) {
            if (space.profileId !== profile.id) continue
            for (const entry of space.tabs.concat(space.history)) {
                const origin = core.origin(entry.url)
                if (origin) known.add(origin)
            }
        }
        const query = filter.text.trim().toLowerCase()
        return Array.from(known).sort().filter(origin => origin.toLowerCase().includes(query))
    }
    spacing: 8

    DetailRow {
        Layout.fillWidth: true
        iconName: "profile"
        title: app.profile?.name || "Chromium"
        detail: "Открытые сайты, история профиля и сайты с отдельными правилами."
    }
    TextField {
        id: filter
        Layout.fillWidth: true
        placeholderText: "Фильтр по адресу"
    }
    Label {
        Layout.fillWidth: true
        visible: siteList.origins.length === 0
        text: filter.text ? "Ничего не найдено" : "В профиле пока нет известных сайтов."
        wrapMode: Text.Wrap
        color: Theme.muted
    }
    Repeater {
        model: siteList.origins
        delegate: ToolAction {
            required property string modelData
            Layout.fillWidth: true
            Layout.maximumWidth: siteList.width
            leading: true
            text: modelData.length > 29 ? modelData.slice(0, 27) + "…" : modelData
            tip: modelData
            iconName: "globe"
            onClicked: {
                app.selectedSiteOrigin = modelData
                app.selectedSiteProfileId = app.profile.id
                app.openPanel("site")
            }
        }
    }
}
