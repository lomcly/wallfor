import QtQuick
import QtQuick.Controls
import QtWebEngine
import "../components"
import "../styles"

WebEngineView {
    id: view
    required property var app
    required property var policy
    required property string tabId
    readonly property string guardToken: "wallfor:" + core.newId() + ":"
    property bool persistNavigation: true
    property bool pageFullscreenAllowed: false
    signal closeRequested()
    property var sitePermissionDecisions: []
    readonly property var grantedSitePermissions: sitePermissionDecisions.reduce((keys, entry) => entry.granted ? keys.concat(entry.keys) : keys, [])
    property string clearStorageToken: ""
    property bool pageReady: false
    property string failure: ""
    property bool hasCertificateError: false
    property var pendingCertificateError: null
    property string hoveredUrlString: ""
    onLinkHovered: hoveredUrl => hoveredUrlString = hoveredUrl.toString()
    readonly property bool isWeb: /^https?:\/\//i.test(url.toString())
    readonly property string secLevel: app.state.securityLevel || "safer"

    backgroundColor: "#ffffff"
    settings.fullScreenSupportEnabled: pageFullscreenAllowed
    settings.screenCaptureEnabled: false
    settings.pluginsEnabled: true
    settings.javascriptEnabled: secLevel !== "safest"
    settings.javascriptCanOpenWindows: secLevel !== "safest"
    settings.javascriptCanAccessClipboard: secLevel !== "safest"
    settings.javascriptCanPaste: secLevel !== "safest"
    settings.localContentCanAccessFileUrls: false
    settings.localContentCanAccessRemoteUrls: false
    settings.unknownUrlSchemePolicy: WebEngineSettings.AllowUnknownUrlSchemesFromUserInteraction
    settings.pdfViewerEnabled: true
    settings.readingFromCanvasEnabled: secLevel !== "safest"
    settings.webGLEnabled: secLevel !== "safest"
    settings.playbackRequiresUserGesture: false
    settings.webRTCPublicInterfacesOnly: true
    userScripts.collection: [
        {
            name: "Wallfor Anti-Fingerprint Shield",
            injectionPoint: WebEngineScript.DocumentCreation,
            worldId: WebEngineScript.MainWorld,
            runsOnSubFrames: true,
            sourceCode: core.antiFingerprintScript()
        }
    ].concat(policy && policy.credentialGuard ? [{
        name: "Wallfor credential confirmation",
        injectionPoint: WebEngineScript.DocumentCreation,
        worldId: WebEngineScript.ApplicationWorld,
        runsOnSubFrames: false,
        sourceCode: core.credentialScript(guardToken)
    }] : [])

    function decision(id, accept) {
        runJavaScript("if (window.__wallforCredentialDecision) window.__wallforCredentialDecision(" +
                      Number(id) + "," + (accept ? "true" : "false") + ")", WebEngineScript.ApplicationWorld)
    }
    function allowed(address) {
        const s = address.toString()
        return /^(https?:\/\/|about:blank$|about:srcdoc$|blob:|data:)/i.test(s)
    }

    onNavigationRequested: request => {
        const urlStr = request.url.toString()
        if (request.isMainFrame) {
            if (/^(mailto:|tel:|tg:|zoommtg:|slack:|viber:|whatsapp:|skype:|steam:)/i.test(urlStr)) {
                request.reject()
                Qt.openUrlExternally(request.url)
                return
            }
            if (!allowed(request.url)) {
                request.reject()
            }
        }
    }
    function rememberSitePermission(keys, permission, granted) {
        sitePermissionDecisions = sitePermissionDecisions.concat({keys, permission, granted})
    }
    function forgetSitePermissions(key) {
        const obsolete = sitePermissionDecisions.filter(entry => !key || entry.keys.includes(key))
        sitePermissionDecisions = sitePermissionDecisions.filter(entry => key && !entry.keys.includes(key))
        for (const entry of obsolete) {
            if (entry.permission.isValid) entry.permission.reset()
        }
    }

    function clearSiteStorage(origin) {
        if (clearStorageToken || core.origin(url) !== origin || !pageReady) return false
        clearStorageToken = "wallfor-storage:" + core.newId() + ":"
        clearDeadline.start()
        runJavaScript(core.siteStorageScript(origin, clearStorageToken), WebEngineScript.ApplicationWorld)
        return true
    }
    function finishSiteStorage(result) {
        if (!clearStorageToken) return
        clearStorageToken = ""
        clearDeadline.stop()
        app.notify(result === "done" ? "Хранилище страницы очищено. Перезагрузите страницу."
                                    : "Удалена только часть данных. Закройте другие вкладки этого сайта и повторите.")
    }
    Timer { id: clearDeadline; interval: 8000; onTriggered: view.finishSiteStorage("partial") }

    property string popupGestureOrigin: ""
    property bool popupBlocked: false

    Timer { id: popupGesture; interval: 3000; onTriggered: view.popupGestureOrigin = "" }
    TapHandler {
        acceptedButtons: Qt.LeftButton
        onPressedChanged: if (pressed && view.isWeb) {
            view.popupGestureOrigin = core.origin(view.url)
            popupGesture.restart()
        }
    }

    onNewWindowRequested: request => {
        const origin = core.origin(url)
        const mode = app.siteControls.rule(policy, origin, "popups")
        if (mode === "block") {
            popupBlocked = true
            if (visible && (app.activeBrowser === view || !persistNavigation))
                app.notify("Всплывающее окно заблокировано настройками сайта.")
            return
        }
        popupBlocked = false
        if (!app.followNewWindow(view, request)) {
            popupBlocked = true
            if (visible && (app.activeBrowser === view || !persistNavigation))
                app.notify("Не удалось открыть вкладку или окно.")
        }
    }
    onFullScreenRequested: request => {
        if (pageFullscreenAllowed && app.setPageFullscreen(view, request.toggleOn))
            request.accept()
        else
            request.reject()
    }
    onWindowCloseRequested: closeRequested()
    onPermissionRequested: permission => app.siteControls.request(view, permission)
    Component.onDestruction: if (app && app.siteControls) app.siteControls.cancel(view)
    onCertificateError: error => {
        hasCertificateError = true
        failure = "Сертификат сайта не подтверждён: " + (error.description || "ошибка сертификата")
        if (error.overridable) {
            pendingCertificateError = error
            error.defer()
        } else {
            error.rejectCertificate()
        }
        app.addEvent("Сертификат отклонён", core.host(error.url), "warn")
    }

    function acceptCertificateError() {
        if (pendingCertificateError) {
            hasCertificateError = false
            failure = ""
            pendingCertificateError.acceptCertificate()
            pendingCertificateError = null
            reload()
        }
    }
    onRegisterProtocolHandlerRequested: request => request.reject()
    onFileSystemAccessRequested: request => request.reject()
    onRenderProcessTerminated: {
        pageReady = false
        failure = "Процесс страницы завершился"
        app.addEvent("Процесс страницы завершился", core.host(url), "warn")
    }
    onJavaScriptConsoleMessage: (level, message, lineNumber, sourceId) => {
        if (clearStorageToken && message.startsWith(clearStorageToken)) {
            finishSiteStorage(message.slice(clearStorageToken.length))
            return
        }
        if (!policy || !policy.credentialGuard || !message.startsWith(guardToken)) return
        try {
            const request = JSON.parse(message.slice(guardToken.length))
            if (request.type === "логина" || request.type === "пароля")
                app.askCredential(view, request)
        } catch (error) {
            app.addEvent("Подтверждение ввода недоступно", "", "warn")
        }
    }
    onLoadingChanged: info => {
        switch (info.status) {
        case WebEngineView.LoadStartedStatus:
            app.cancelCredential(view)
            popupGesture.stop()
            popupGestureOrigin = ""
            popupBlocked = false
            app.siteControls.cancel(view)
            forgetSitePermissions("")
            finishSiteStorage("partial")
            pageReady = false
            failure = ""
            hasCertificateError = false
            pendingCertificateError = null
            break
        case WebEngineView.LoadSucceededStatus:
            pageReady = true
            failure = ""
            if (persistNavigation && isWeb) app.recordVisit(tabId, url.toString(), title)
            break
        case WebEngineView.LoadFailedStatus:
            if (info.errorCode === -3 || info.errorCode === -20 || !info.isMainFrame || pageReady)
                break
            pageReady = false
            if (!failure && isWeb) {
                const message = info.errorString || "Не удалось открыть страницу"
                failure = core.usesTorProxy && /PROXY_CONNECTION_FAILED|SOCKS_CONNECTION_FAILED/.test(message)
                    ? "Прокси Tor недоступен. Проверьте подключение Tor и обновите страницу."
                    : message
            }
            break
        }
    }
    onUrlChanged: if (persistNavigation && isWeb) app.updateTab(tabId, url.toString(), title, icon)
    onTitleChanged: if (persistNavigation && isWeb && title) app.updateTab(tabId, url.toString(), title, icon)
    onIconChanged: if (persistNavigation && isWeb) app.updateTab(tabId, url.toString(), title, icon)

    function zoomIn() {
        if (zoomFactor < 3.0) zoomFactor = Math.min(3.0, Math.round((zoomFactor + 0.1) * 10) / 10)
    }
    function zoomOut() {
        if (zoomFactor > 0.3) zoomFactor = Math.max(0.3, Math.round((zoomFactor - 0.1) * 10) / 10)
    }
    function zoomReset() {
        zoomFactor = 1.0
    }
    function openFindBar() {
        findBar.openAndFocus()
    }

    WheelHandler {
        acceptedModifiers: Qt.ControlModifier
        onWheel: event => {
            if (event.angleDelta.y > 0) view.zoomIn()
            else if (event.angleDelta.y < 0) view.zoomOut()
        }
    }

    FindBar {
        id: findBar
        visible: false
        targetView: view
        z: 10
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 12
    }

    Rectangle {
        id: linkPreviewPill
        visible: view.hoveredUrlString !== ""
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.margins: 8
        z: 30
        height: 24
        width: Math.min(parent.width - 24, linkPreviewText.implicitWidth + 16)
        radius: 6
        color: Theme.raised
        border.color: Theme.line
        border.width: 1

        Text {
            id: linkPreviewText
            anchors.centerIn: parent
            width: parent.width - 16
            text: view.hoveredUrlString
            color: Theme.text
            font.family: Theme.family
            font.pixelSize: 11
            elide: Text.ElideMiddle
        }
    }

    onContextMenuRequested: request => {
        request.accepted = true
        pageMenu.openFor(request)
    }

    // The Menu ListView reserves space even for invisible rows. Use the
    // request state directly so layout is correct before the popup opens.
    component PageAction: ContextAction {
        required property bool available
        visible: available
        height: available ? implicitHeight : 0
    }

    component PageSeparator: MenuSeparator {
        required property bool available
        visible: available
        height: available ? implicitHeight : 0
    }

    Menu {
        id: pageMenu
        width: 250
        padding: 4
        background: Rectangle { radius: Theme.radius; color: Theme.surface; border.color: Theme.line }

        property var ctxRequest: null
        readonly property bool hasLink: !!ctxRequest && !!ctxRequest.linkUrl.toString()
        readonly property bool hasMedia: !!ctxRequest && !!ctxRequest.mediaUrl.toString()
        readonly property bool hasSelection: !!ctxRequest && !!ctxRequest.selectedText
        readonly property bool editable: !!ctxRequest && ctxRequest.isContentEditable

        function openFor(req) {
            ctxRequest = req
            popup(view, req.position.x, req.position.y)
        }

        PageAction {
            available: pageMenu.hasLink
            text: "Открыть ссылку в новой вкладке"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.linkUrl.toString())
                app.newTab(pageMenu.ctxRequest.linkUrl.toString(), true)
        }
        PageAction {
            available: pageMenu.hasLink
            text: "Открыть ссылку в фоне"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.linkUrl.toString())
                app.newTab(pageMenu.ctxRequest.linkUrl.toString(), false)
        }
        PageAction {
            available: pageMenu.hasLink
            text: "Открыть в разделённом виде"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.linkUrl.toString())
                app.openLinkInSplit(pageMenu.ctxRequest.linkUrl.toString())
        }
        PageAction {
            available: pageMenu.hasLink
            text: "Копировать адрес ссылки"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.linkUrl.toString())
                core.copyToClipboard(pageMenu.ctxRequest.linkUrl.toString())
        }
        PageSeparator { available: pageMenu.hasLink }

        PageAction {
            available: pageMenu.hasMedia
            text: "Открыть изображение в новой вкладке"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.mediaUrl.toString())
                app.newTab(pageMenu.ctxRequest.mediaUrl.toString(), true)
        }
        PageAction {
            available: pageMenu.hasMedia
            text: "Копировать адрес изображения"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.mediaUrl.toString())
                core.copyToClipboard(pageMenu.ctxRequest.mediaUrl.toString())
        }
        PageAction {
            available: pageMenu.hasMedia
            text: "Сохранить изображение"
            onTriggered: view.triggerWebAction(WebEngineView.DownloadImageToDisk)
        }
        PageSeparator { available: pageMenu.hasMedia }

        PageAction {
            available: pageMenu.hasSelection
            text: "Копировать"
            onTriggered: if (pageMenu.ctxRequest) core.copyToClipboard(pageMenu.ctxRequest.selectedText)
        }
        PageAction {
            available: pageMenu.hasSelection
            text: "Искать в интернете"
            onTriggered: if (pageMenu.ctxRequest && pageMenu.ctxRequest.selectedText)
                app.newTab(pageMenu.ctxRequest.selectedText.trim(), true)
        }
        PageSeparator { available: pageMenu.hasSelection }

        PageAction {
            available: pageMenu.editable
            text: "Отменить"
            onTriggered: view.triggerWebAction(WebEngineView.Undo)
        }
        PageAction {
            available: pageMenu.editable
            text: "Вырезать"
            onTriggered: view.triggerWebAction(WebEngineView.Cut)
        }
        PageAction {
            available: pageMenu.editable
            text: "Вставить"
            onTriggered: view.triggerWebAction(WebEngineView.Paste)
        }
        PageAction {
            available: pageMenu.editable
            text: "Выделить всё"
            onTriggered: view.triggerWebAction(WebEngineView.SelectAll)
        }
        PageSeparator { available: pageMenu.editable }

        ContextAction {
            text: "Назад"
            enabled: view.canGoBack
            onTriggered: view.goBack()
        }
        ContextAction {
            text: "Вперёд"
            enabled: view.canGoForward
            onTriggered: view.goForward()
        }
        ContextAction {
            text: "Перезагрузить"
            onTriggered: view.reload()
        }
        MenuSeparator {}

        ContextAction {
            text: "Найти на странице... (Ctrl+F)"
            onTriggered: view.openFindBar()
        }
        ContextAction {
            text: "Просмотреть код (DevTools)"
            enabled: localDevToolsAvailable
            onTriggered: app.openTrafficInspector()
        }
    }
}
