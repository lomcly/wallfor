import QtQuick
import QtQuick.Controls
import QtWebEngine
import "../pages"
import "../styles"
import "BrowserFingerprint.js" as Fingerprint

Item {
    id: deck
    required property var app
    required property Item profileOwner
    property var views: ({})
    property var profiles: ({})
    property var popups: []
    property var shownIds: !app.workspace ? [] : app.workspace.split.length > 1 ? app.workspace.split : [app.workspace.active]

    function profileFor(settings) {
        if (!profiles[settings.id]) {
            const profile = profileComponent.createObject(deck.profileOwner, {
                offTheRecord: settings.temporary,
                storageName: settings.temporary ? "" : (core.isolatedProfileId ? "proxy-" : "") + settings.id
            })
            core.traffic.attach(profile, settings.name)
            core.siteCookies.attach(profile)
            profiles[settings.id] = profile
        }
        updateProfile(settings)
        return profiles[settings.id]
    }

    function updateProfile(settings) {
        const browserProfile = profiles[settings.id]
        if (!browserProfile) return
        const system = WebEngine.defaultProfile
        const preset = Fingerprint.preset(settings.fingerprintPreset)
        const generated = preset && Fingerprint.generate(preset.id, system.httpUserAgent, "")
        browserProfile.httpUserAgent = generated ? generated.userAgent : settings.userAgent || system.httpUserAgent
        const hints = browserProfile.clientHints
        hints.arch = preset ? "x86" : system.clientHints.arch
        hints.bitness = preset ? "64" : system.clientHints.bitness
        hints.platformVersion = preset ? preset.platformVersion : system.clientHints.platformVersion
        hints.model = preset ? "" : system.clientHints.model
        hints.wow64 = preset ? false : system.clientHints.wow64
        browserProfile.httpAcceptLanguage = settings.acceptLanguage || WebEngine.defaultProfile.httpAcceptLanguage
        hints.platform = preset ? preset.platform : settings.platformHint || system.clientHints.platform
        hints.mobile = !preset && settings.mobileHint === true
        hints.isAllClientHintsEnabled = settings.detailedHints !== false
    }

    function ensure(tab, settings) {
        if (!views[tab.id]) {
            const wrapper = pane.createObject(deck, {tabId: tab.id, webProfile: profileFor(settings),
                                                   initialUrl: tab.url, profileId: settings.id})
            views = Object.assign({}, views, {[tab.id]: wrapper})
        }
        return views[tab.id]
    }

    function sync() {
        if (!app.workspace || !app.profile || app.externalProfile) return
        for (const tab of app.workspace.tabs) {
            if (shownIds.indexOf(tab.id) !== -1) ensure(tab, app.profile)
        }
    }

    function openPopup(source, request) {
        const geometry = request.requestedGeometry
        if (popups.length >= 3) return false
        const popup = popupComponent.createObject(deck, {
            parent: Overlay.overlay,
            opener: source,
            tabId: source.tabId,
            webProfile: source.profile,
            settingsPolicy: source.policy,
            requestedWidth: geometry.width,
            requestedHeight: geometry.height
        })
        if (!popup) return false
        popups = popups.concat(popup)
        popup.closed.connect(() => {
            for (const child of popups.slice()) {
                if (child.opener === popup.web) child.close()
            }
            popups = popups.filter(item => item !== popup)
            popup.destroy()
        })
        request.openIn(popup.web)
        popup.open()
        return true
    }

    function closeTopPopup() {
        const popup = popups[popups.length - 1]
        if (!popup || !popup.visible) return false
        popup.close()
        return true
    }

    function closePopups(tabId) {
        for (const popup of popups.slice().reverse()) {
            if (!tabId || popup.tabId === tabId)
                popup.close()
        }
    }

    function remove(id) {
        closePopups(id)
        const item = views[id]
        if (!item) return
        app.cancelCredential(item.web)
        const next = Object.assign({}, views)
        delete next[id]
        views = next
        item.destroy()
    }

    function browser(id) { return views[id] ? views[id].web : null }
    function removeProfile(id) {
        if (profiles[id]) {
            profiles[id].destroy()
            delete profiles[id]
        }
    }

    onShownIdsChanged: Qt.callLater(sync)
    Component.onCompleted: Qt.callLater(sync)

    Component {
        id: popupComponent
        BrowserPopup { app: deck.app; browserDeck: deck }
    }

    Component {
        id: profileComponent
        WebEngineProfile {
            id: nativeProfile
            onPresentNotification: notification => deck.app.siteControls.present(nativeProfile, notification)
            persistentCookiesPolicy: WebEngineProfile.OnlyPersistentCookies
            persistentPermissionsPolicy: WebEngineProfile.AskEveryTime
            onDownloadRequested: download => deck.app.requestDownload(download)
        }
    }

    Component {
        id: pane
        Item {
            id: slot
            required property string tabId
            required property string profileId
            required property string initialUrl
            required property var webProfile
            property alias web: web
            readonly property int position: deck.shownIds.indexOf(tabId)
            readonly property int gap: deck.shownIds.length > 1 ? 1 : 0
            x: hasFullscreen ? 0 : Math.max(0, position) * (width + gap)
            width: hasFullscreen ? deck.width : Math.max(0, (deck.width - gap * (deck.shownIds.length - 1)) / Math.max(1, deck.shownIds.length))
            height: deck.height
            visible: hasFullscreen ? focusedFullscreen : position >= 0
            clip: true
            readonly property bool focusedFullscreen: deck.app.fullscreenPage === web
            readonly property bool hasFullscreen: !!deck.app.fullscreenPage


            ChromiumView {
                id: web
                anchors.fill: parent
                app: deck.app
                tabId: slot.tabId
                profile: slot.webProfile
                policy: deck.app.profileById(slot.profileId)
                pageFullscreenAllowed: true
                url: slot.initialUrl || "about:blank"
                visible: isWeb || web.loading || (web.url.toString() !== "about:blank" && web.url.toString() !== "")
                onActiveFocusChanged: if (activeFocus && slot.visible) app.focusPane(tabId)
                onCloseRequested: app.closeTab(slot.tabId)
            }
            Workspace {
                anchors.fill: parent
                visible: !web.visible
                app: deck.app
                tabId: slot.tabId
            }
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 2
                color: deck.app.workspace && deck.app.workspace.active === slot.tabId ? Theme.accent : Theme.line
                visible: !slot.hasFullscreen && deck.shownIds.length > 1
            }
        }
    }
}
