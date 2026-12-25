import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "../components"
import "../styles"

ColumnLayout {
    id: site
    required property var app
    readonly property var web: app.activeBrowser
    readonly property string pageOrigin: web?.isWeb ? core.origin(web.url) : ""
    readonly property string siteOrigin: app.selectedSiteProfileId === app.profile?.id && app.selectedSiteOrigin
                                         ? app.selectedSiteOrigin : pageOrigin
    readonly property bool openHere: !!siteOrigin && siteOrigin === pageOrigin
    readonly property var engineProfile: web?.profile || null
    readonly property int cookieCount: {
        core.siteCookies.revision
        return core.siteCookies.count(engineProfile, siteOrigin)
    }
    spacing: 10

    Label {
        Layout.fillWidth: true
        visible: !site.siteOrigin
        text: "Откройте веб-страницу, чтобы управлять её разрешениями и данными."
        color: Theme.secondary
        wrapMode: Text.Wrap
    }

    ColumnLayout {
        visible: !!site.siteOrigin
        Layout.fillWidth: true
        spacing: 11

        DetailRow {
            Layout.fillWidth: true
            title: site.siteOrigin
            detail: (site.app.profile?.name || "Chromium") + " · "
                    + (core.activeProxy ? (core.usesTorProxy ? "Прокси Tor" : core.activeProxy) : site.app.routeLabel)
            iconName: !site.openHere ? "globe" : site.app.pageState === "https" ? "lock" : "warning"
        }
        SitePermissionRows { Layout.fillWidth: true; app: site.app; siteOrigin: site.siteOrigin }
        Label {
            Layout.fillWidth: true
            visible: site.openHere && site.web.grantedSitePermissions.length > 0
            text: !visible ? "" : "Разрешено на этой странице — "
                + app.siteControls.kinds.filter(item => site.web.grantedSitePermissions.includes(item.key))
                                        .map(item => item.label).join(", ")
            color: Theme.accent
            wrapMode: Text.Wrap
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.line }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            ToolAction {
                Layout.fillWidth: true
                text: (site.app.profile?.canvasAllowed !== false ? "Canvas: ВКЛ" : "Canvas: ВЫКЛ")
                outlined: true
                tip: "Переключить доступ к Canvas для профиля (влияет на карты, графику и проверки)"
                onClicked: site.app.setProfileOption("canvasAllowed", !(site.app.profile?.canvasAllowed !== false), true)
            }
            ToolAction {
                Layout.fillWidth: true
                text: (site.app.profile?.webglAllowed !== false ? "WebGL: ВКЛ" : "WebGL: ВЫКЛ")
                outlined: true
                tip: "Переключить доступ к WebGL для профиля (влияет на 3D-графику и аппаратное ускорение)"
                onClicked: site.app.setProfileOption("webglAllowed", !(site.app.profile?.webglAllowed !== false), true)
            }
        }
        DetailRow {
            Layout.fillWidth: true
            title: "Cookies, доступные сайту"
            detail: site.cookieCount.toString()
            iconName: "globe"
        }
        ToolAction {
            Layout.fillWidth: true
            outlined: true
            text: "Удалить cookies"
            enabled: site.cookieCount > 0
            onClicked: {
                const selectedOrigin = site.siteOrigin
                const profile = site.engineProfile
                app.confirm("Удалить cookies?", selectedOrigin + "\n\nОбщие cookies домена могут использоваться его поддоменами. Сайт может попросить снова войти.",
                            "Удалить", () => core.siteCookies.clearForSite(profile, selectedOrigin))
            }
        }
        ToolAction {
            Layout.fillWidth: true
            outlined: true
            text: "Очистить хранилище страницы"
            enabled: site.openHere && site.web.pageReady && !site.web.clearStorageToken
            onClicked: {
                const selectedOrigin = site.siteOrigin
                const view = site.web
                app.confirm("Очистить хранилище страницы?", selectedOrigin + "\n\nБудут очищены локальное хранилище, базы IndexedDB и Cache Storage. Cookies удаляются отдельно.",
                            "Очистить", () => {
                    if (!view?.clearSiteStorage(selectedOrigin))
                        app.notify("Страница изменилась. Откройте настройки этого сайта снова.")
                })
            }
        }
        Label {
            Layout.fillWidth: true
            visible: !site.openHere
            text: "Откройте сайт, чтобы очистить локальное хранилище страницы."
            color: Theme.muted
            wrapMode: Text.Wrap
        }
        ToolAction {
            Layout.fillWidth: true
            text: "К списку сайтов"
            iconName: "left"
            onClicked: app.openPanel("siteData")
        }
    }
}
