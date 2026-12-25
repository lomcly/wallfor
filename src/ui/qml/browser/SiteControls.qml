import QtQuick
import QtQuick.Controls
import QtWebEngine
import "../dialogs"

Item {
    id: controls
    required property var app
    required property var deck
    property var pending: null
    readonly property var kinds: [
        {key: "camera", label: "Камера"},
        {key: "microphone", label: "Микрофон"},
        {key: "location", label: "Геолокация"},
        {key: "notifications", label: "Уведомления"},
        {key: "popups", label: "Всплывающие окна"}
    ]

    function rule(profile, origin, key) {
        const site = (profile?.sitePermissions || {})[origin] || {}
        return site[key] || (profile?.permissionDefaults || {})[key] || (key === "popups" ? "ask" : "block")
    }

    function setRule(profile, origin, key, value) {
        if (!profile) return
        if (!origin) {
            profile.permissionDefaults = profile.permissionDefaults || {}
            profile.permissionDefaults[key] = value
        } else {
            profile.sitePermissions = profile.sitePermissions || {}
            const rules = profile.sitePermissions[origin] || {}
            if (value) rules[key] = value
            else delete rules[key]
            if (Object.keys(rules).length) profile.sitePermissions[origin] = rules
            else delete profile.sitePermissions[origin]
        }
        app.changed()
        for (const view of allViews()) {
            if (view.policy?.id !== profile.id || (origin && core.origin(view.url) !== origin)) continue
            const revoke = view.grantedSitePermissions.includes(key)
                && rule(view.policy, core.origin(view.url), key) === "block"
            view.forgetSitePermissions(key)
            if (revoke) view.reload()
        }
        if (pending && pending.view.policy?.id === profile.id
                && pending.keys.some(item => rule(pending.view.policy, pending.origin, item) !== "ask"))
            finish(false)
    }

    function allViews() {
        return Object.values(deck.views).map(slot => slot.web).concat(deck.popups.map(popup => popup.web))
    }

    function allowed(view, origin) {
        return view && view.visible && (app.activeBrowser === view || deck.popups[deck.popups.length - 1]?.web === view)
                && !!origin && core.origin(view.url) === origin && view.pageReady && !view.hasCertificateError
    }

    function request(view, permission) {
        const keys = ({
            [WebEnginePermission.MediaVideoCapture]: ["camera"],
            [WebEnginePermission.MediaAudioCapture]: ["microphone"],
            [WebEnginePermission.MediaAudioVideoCapture]: ["camera", "microphone"],
            [WebEnginePermission.Geolocation]: ["location"],
            [WebEnginePermission.Notifications]: ["notifications"]
        })[permission.permissionType]
        const origin = core.origin(permission.origin)
        if (!keys || !allowed(view, origin) || pending || app.credential || app.waitingDownload
                || keys.some(key => rule(view.policy, origin, key) !== "ask")) {
            permission.deny()
            if (keys && origin && core.origin(view.url) === origin)
                view.rememberSitePermission(keys, permission, false)
            return
        }
        pending = {view, permission, origin, keys}
        permissionDialog.message = origin + "\n\n"
            + keys.map(key => kinds.find(item => item.key === key).label).join(" и ")
            + ". Разрешение действует до ухода со страницы."
        permissionDialog.open()
    }

    function finish(accepted) {
        const current = pending
        pending = null
        if (!current) return
        if (accepted && allowed(current.view, current.origin)
                && current.keys.every(key => rule(current.view.policy, current.origin, key) === "ask")) {
            current.permission.grant()
            current.view.rememberSitePermission(current.keys, current.permission, true)
            app.addEvent("Разрешение сайта выдано", core.host(current.origin), "")
        } else {
            current.permission.deny()
            if (current.view && core.origin(current.view.url) === current.origin)
                current.view.rememberSitePermission(current.keys, current.permission, false)
        }
        permissionDialog.close()
    }

    function present(profile, notification) {
        const origin = core.origin(notification.origin)
        const view = deck.popups[deck.popups.length - 1]?.web || app.activeBrowser
        if (!allowed(view, origin) || view.profile !== profile
                || !view.grantedSitePermissions.includes("notifications")
                || rule(view.policy, origin, "notifications") !== "ask") {
            notification.close()
            return
        }
        app.notify(origin + "\n" + notification.title.slice(0, 100) + "\n" + notification.message.slice(0, 220))
        notification.show()
        notification.close()
    }

    function cancel(view) {
        if (pending?.view === view) finish(false)
    }

    ConfirmAction {
        id: permissionDialog
        parent: Overlay.overlay
        title: "Разрешение сайта"
        acceptText: "Разрешить один раз"
        onAccepted: controls.finish(true)
        onRejected: controls.finish(false)
        onClosed: if (controls.pending) controls.finish(false)
    }
}
