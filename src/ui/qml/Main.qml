import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtWebEngine
import "browser"
import "browser/BrowserFingerprint.js" as Fingerprint
import "components"
import "dialogs"
import "styles"

ApplicationWindow {
    id: wallfor
    width: 1440
    height: 900
    minimumWidth: 850
    minimumHeight: 560
    visible: true
    title: core.x11Host ? "Wallfor — окна XWayland" : core.isolatedProfileId && profile ? "Wallfor — " + profile.name : "Wallfor"
    color: Theme.canvas
    font.family: Theme.family
    palette.window: Theme.surface
    palette.base: Theme.canvas
    palette.text: Theme.text
    palette.windowText: Theme.text
    palette.button: Theme.surface
    palette.buttonText: Theme.text
    palette.highlight: Theme.accentSurface
    palette.highlightedText: Theme.text

    property var state: ({})
    property var events: []
    property var downloadList: []
    property var recentlyClosed: ({})
    property var credential: null
    readonly property alias siteControls: siteControls
    property string selectedSiteOrigin: ""
    property string selectedSiteProfileId: ""
    property var waitingDownload: null
    property string contextTab: ""
    property string panel: ""
    property bool warningBannerDismissed: false
    property bool embeddedAppCollapsed: false
    property var fullscreenPage: null
    property int visibilityBeforePageFullscreen: Window.Windowed
    readonly property bool hasEmbeddedApp: !!core.embeddedWindows.window

    onHasEmbeddedAppChanged: embeddedAppCollapsed = false
    readonly property var sections: [
        {id: "security", label: "Безопасность", icon: "shield", keywords: "firewalld selinux аудит сертификаты", pinned: true},
        {id: "network", label: "Сеть", icon: "network", keywords: "dns ipv4 ipv6 маршруты", pinned: true},
        {id: "profiles", label: "Профили", icon: "profile", keywords: "изолированные сессии", pinned: true},
        {id: "privacy", label: "Приватность", icon: "fingerprint", keywords: "отпечаток разрешения ввод", pinned: true},
        {id: "bookmarks", label: "Закладки", icon: "bookmark", keywords: "закладки избранное", pinned: true},
        {id: "settings", label: "Настройки", icon: "settings", keywords: "вкладки история", pinned: true},
        {id: "traffic", label: "Трафик", icon: "activity", keywords: "запросы домены журнал", pinned: false},
        {id: "site", label: "Этот сайт", icon: "globe", keywords: "", pinned: false, contextual: true},
        {id: "sitePermissions", label: "Разрешения сайтов", icon: "lock", keywords: "камера микрофон", pinned: false},
        {id: "siteData", label: "Данные сайтов", icon: "globe", keywords: "cookies хранилище", pinned: false},
        {id: "downloads", label: "Загрузки", icon: "download", keywords: "файлы", pinned: false},
        {id: "history", label: "История", icon: "history", keywords: "посещения", pinned: false},
        {id: "diagnostics", label: "Диагностика", icon: "activity", keywords: "проверка сети", pinned: false},
        {id: "tor", label: "Tor Browser", icon: "tor", keywords: "тор", pinned: false}
    ]
    property string message: ""
    readonly property var workspace: (state.workspaces || []).find(item => item.id === state.currentWorkspace) || null
    readonly property var profile: workspace ? profileById(workspace.profileId) : null
    readonly property bool externalProfile: false
    readonly property var activeBrowser: workspace ? deck.browser(workspace.active) : null
    readonly property var network: core.audit.network || ({})
    readonly property string routeLabel: !network.routes4 || !network.routes6 ? "Маршрут не определён"
        : network.routes4.length || network.routes6.length ? "Системный маршрут" : "Нет маршрута по умолчанию"
    readonly property color routeInk: !network.routes4 || !network.routes6 ? Theme.muted
        : network.routes4.length || network.routes6.length ? Theme.secondary : Theme.warn
    readonly property bool twitchCodecMissing: core.h264DecoderMissing && !!activeBrowser?.isWeb
        && /(^|\.)twitch\.tv$/i.test(core.host(activeBrowser.url))
    readonly property string pageState: !activeBrowser || !activeBrowser.isWeb ? "blank"
        : activeBrowser.hasCertificateError ? "certificate" : activeBrowser.failure ? "error"
        : activeBrowser.loading || !activeBrowser.pageReady ? "loading"
        : activeBrowser.url.toString().startsWith("https:") ? "https" : "http"

    function profileById(id) { return (state.profiles || []).find(item => item.id === id) || null }
    function blank(url) { return {id: core.newId(), title: url ? core.host(url) || url : "Новая вкладка", url: url || "", icon: ""} }
    function browserForTab(tabId) { return deck.browser(tabId) }
    function toggleTabMute(tabId) {
        const view = deck.browser(tabId)
        if (view) view.audioMuted = !view.audioMuted
    }
    function duplicateTab(tabId) {
        if (!workspace) return
        const tab = workspace.tabs.find(t => t.id === tabId)
        if (tab) newTab(tab.url, true)
    }
    function openLinkInSplit(url) {
        const id = newTab(url, false)
        splitWith(id)
    }
    function nextTab(offset) {
        if (!workspace || workspace.tabs.length < 2) return
        const currentIndex = workspace.tabs.findIndex(tab => tab.id === workspace.active)
        if (currentIndex < 0) return
        const nextIndex = (currentIndex + offset + workspace.tabs.length) % workspace.tabs.length
        selectTab(workspace.tabs[nextIndex].id)
    }
    function isBookmarked(url) {
        if (!url || !state.bookmarks) return false
        return state.bookmarks.some(item => item.url === url)
    }
    function toggleBookmark(url, title) {
        if (!url) return
        if (!state.bookmarks) state.bookmarks = []
        const index = state.bookmarks.findIndex(item => item.url === url)
        if (index >= 0) {
            state.bookmarks.splice(index, 1)
            notify("Закладка удалена")
        } else {
            const name = title || core.host(url) || url
            state.bookmarks.unshift({
                id: core.newId(),
                title: name,
                url: url,
                createdAt: Qt.formatDateTime(new Date(), "yyyy-MM-dd HH:mm")
            })
            notify("Добавлено в закладки: «" + name + "»")
        }
        changed()
    }
    function removeBookmark(id) {
        if (!state.bookmarks) return
        state.bookmarks = state.bookmarks.filter(item => item.id !== id)
        changed()
    }
    function changed() {
        state = JSON.parse(JSON.stringify(state))
        saveTimer.restart()
    }
    function setSetting(key, value) {
        state[key] = value
        changed()
    }
    function setPageFullscreen(page, enabled) {
        if (enabled) {
            if (fullscreenPage || page !== activeBrowser) return false
            visibilityBeforePageFullscreen = visibility
            fullscreenPage = page
            showFullScreen()
            notify(core.origin(page.url) + " · Esc — выйти из полноэкранного режима")
        } else if (fullscreenPage === page) {
            fullscreenPage = null
            visibility = visibilityBeforePageFullscreen
        }
        return true
    }
    function exitPageFullscreen() {
        const page = fullscreenPage
        if (!page) return
        page.fullScreenCancelled()
        setPageFullscreen(page, false)
    }
    onActiveBrowserChanged: {
        warningBannerDismissed = false
        if (fullscreenPage && fullscreenPage !== activeBrowser) exitPageFullscreen()
    }
    onVisibilityChanged: if (fullscreenPage && visibility !== Window.FullScreen) exitPageFullscreen()

    function toggleSidebar() { setSetting("sidebar", !state.sidebar) }
    function setTabPlacement(onTop) {
        state.horizontalTabs = onTop
        if (!onTop) state.sidebar = true
        changed()
    }
    function togglePanel(name) { panel = panel === name ? "" : name }
    function openSiteSettings() {
        if (!activeBrowser?.isWeb) return
        selectedSiteOrigin = ""
        togglePanel("site")
    }
    function openPanel(name) { panel = name }
    function openSectionPicker() { sectionPicker.open() }
    function openDesktopWindows() {
        if (core.embeddedWindows.window) core.embeddedWindows.detach()
        else desktopWindows.open()
    }
    function selectWorkspace(id) {
        if (state.currentWorkspace === id) return
        deck.closePopups("")
        setSetting("currentWorkspace", id)
        Qt.callLater(deck.sync)
    }
    function createWorkspaceDialog() {
        if (core.isolatedProfileId) return
        namer.title = "Новое пространство"
        namer.profile = false
        namer.open()
    }
    function createProfileDialog() {
        if (core.isolatedProfileId || core.x11Host) return
        namer.title = "Новый профиль"
        namer.profile = true
        namer.open()
    }
    function createWorkspace(name) {
        const tab = blank("")
        const item = {id: core.newId(), name, profileId: profile.id, tabs: [tab], active: tab.id, split: [], history: []}
        state.workspaces.push(item)
        selectWorkspace(item.id)
    }
    function newProfile(name, temporary) {
        return {id: core.newId(), name, temporary, credentialGuard: false,
                canvasAllowed: true, webglAllowed: true, publicWebrtc: true,
                userAgent: "", acceptLanguage: "", proxy: "", platformHint: "", mobileHint: false,
                detailedHints: false, torRoute: false}
    }
    function createProfile(name, temporary) {
        const item = newProfile(name, temporary)
        const generated = Fingerprint.generate(Qt.platform.os === "windows" ? "windows" : Qt.platform.os === "osx" ? "mac" : "linux", WebEngine.defaultProfile.httpUserAgent, "")
        if (generated) Object.assign(item, generated)
        state.profiles.push(item)
        changed()
        useProfile(item.id)
    }
    function openTorChromium() {
        const name = "Chromium через Tor"
        let target = state.profiles.find(item => item.torRoute ||
            (item.temporary && item.name === name && item.proxy === core.torProxyAddress))
        if (!target) {
            target = newProfile(name, true)
            state.profiles.push(target)
        }
        target.proxy = core.torProxyAddress
        target.torRoute = true
        changed()
        openProxyProfile(target.id)
    }
    function resetTemporarySession() {
        if (!profile || !profile.temporary) return
        const profileId = profile.id
        const profileName = profile.name
        confirm("Завершить временный сеанс?", "Будут закрыты вкладки и очищены данные сайтов профиля «" +
            profileName + "» во всех его пространствах.", "Завершить", () => {
            for (const space of state.workspaces.filter(item => item.profileId === profileId)) {
                for (const tab of space.tabs) deck.remove(tab.id)
                const clean = blank("")
                space.tabs = [clean]
                space.active = clean.id
                space.split = []
                space.history = []
                delete recentlyClosed[space.id]
            }
            const temporary = profileById(profileId)
            if (temporary) temporary.sitePermissions = {}
            deck.removeProfile(profileId)
            changed()
            Qt.callLater(deck.sync)
        })
    }
    function useProfile(id) {
        if (!workspace || core.isolatedProfileId) return
        const chosen = profileById(id)
        if (!chosen) return
        if (chosen.proxy) { openProxyProfile(id); return }
        if (workspace.profileId === id) return
        const workspaceId = workspace.id
        function assign() {
            const destination = state.workspaces.find(item => item.id === workspaceId)
            if (!destination) return
            for (const tab of destination.tabs) deck.remove(tab.id)
            delete recentlyClosed[destination.id]
            const tab = blank("")
            destination.profileId = id
            destination.tabs = [tab]
            destination.active = tab.id
            destination.split = []
            destination.history = []
            changed()
            Qt.callLater(deck.sync)
        }
        if (workspace.tabs.some(tab => tab.url) || workspace.history.length) {
            confirm("Сменить профиль?", "Откроется пустая вкладка профиля «" + chosen.name +
                    "». Текущие вкладки и история этого пространства будут очищены.", "Сменить профиль", assign)
        } else {
            assign()
        }
    }
    function editBrowserProfile(id) {
        const selected = profileById(id)
        if (!selected || selected.torRoute || core.isolatedProfileId) return
        profileSettings.profile = selected
        profileSettings.open()
    }
    function saveBrowserProfile(id, settings) {
        const selected = profileById(id)
        if (!selected || selected.torRoute || core.isolatedProfileId) return
        if (selected.proxy !== settings.proxy && settings.proxy) {
            for (const space of state.workspaces.filter(item => item.profileId === id)) {
                for (const tab of space.tabs) deck.remove(tab.id)
            }
        }
        selected.userAgent = settings.userAgent
        selected.acceptLanguage = settings.acceptLanguage
        selected.proxy = settings.proxy
        selected.platformHint = settings.platformHint
        selected.fingerprintPreset = settings.fingerprintPreset
        selected.mobileHint = settings.mobileHint
        selected.detailedHints = settings.detailedHints
        selected.canvasAllowed = settings.canvasAllowed
        selected.webglAllowed = settings.webglAllowed
        selected.publicWebrtc = settings.publicWebrtc
        changed()
        deck.updateProfile(selected)
        Qt.callLater(deck.sync)
    }
    function openProxyProfile(id) {
        if (!core.save(state)) {
            notify(core.error || "Параметры профиля не удалось сохранить.")
            return
        }
        const selected = profileById(id)
        if (selected && selected.torRoute) {
            const error = core.prepareTorProxy(state.torLauncher || "")
            if (error) {
                panel = "tor"
                notify(error)
                return
            }
        }
        const error = core.openProfile(id)
        if (error) notify(error)
    }
    function setProfileOption(key, enabled, reload) {
        if (!profile || profile[key] === enabled) return
        const id = profile.id
        profile[key] = enabled
        changed()
        if (reload) Qt.callLater(() => {
            for (const item of state.workspaces.filter(item => item.profileId === id)) {
                for (const tab of item.tabs) {
                    const view = deck.browser(tab.id)
                    if (view && view.isWeb) view.reload()
                }
            }
        })
    }
    function selectTab(id) {
        if (!workspace || !workspace.tabs.some(tab => tab.id === id) || workspace.active === id) return
        workspace.active = id
        if (workspace.split.length && !workspace.split.includes(id)) workspace.split = []
        changed()
        Qt.callLater(deck.sync)
    }
    function focusPane(id) {
        if (workspace && workspace.split.includes(id)) selectTab(id)
    }
    function openBlankTab() {
        newTab()
        toolbar.focusAddress()
    }
    function newTab(url, activate) {
        if (!workspace) return ""
        const child = blank(typeof url === "string" ? url : "")
        workspace.tabs.push(child)
        if (activate === false) changed()
        else selectTab(child.id)
        return child.id
    }
    function closeTab(id) { closeTabs([id]) }
    function closeTabs(ids) {
        const space = workspace
        if (!space || !ids.length) return
        const closing = space.tabs.filter(tab => ids.includes(tab.id))
        if (!closing.length) return
        const activeIndex = space.tabs.findIndex(tab => tab.id === space.active)
        const previous = closing.filter(tab => !!tab.url).reverse()
        const activeClosed = previous.findIndex(tab => tab.id === space.active)
        if (activeClosed > 0) previous.unshift(previous.splice(activeClosed, 1)[0])
        if (previous.length)
            recentlyClosed = Object.assign({}, recentlyClosed, {[space.id]: previous.concat(recentlyClosed[space.id] || []).slice(0, 20)})

        const survivors = space.tabs.filter(tab => !ids.includes(tab.id))
        const nextTab = space.tabs.slice(activeIndex).find(tab => !ids.includes(tab.id))
        space.tabs = survivors.length ? survivors : [blank("")]
        space.split = space.split.filter(id => !ids.includes(id))
        if (ids.includes(space.active))
            space.active = space.split[0] || nextTab?.id || space.tabs[space.tabs.length - 1].id
        if (space.split.length < 2) space.split = []
        for (const tab of closing) deck.remove(tab.id)
        changed()
        Qt.callLater(deck.sync)
    }
    function closeTabsAround(id, mode) {
        if (!workspace) return
        const index = workspace.tabs.findIndex(tab => tab.id === id)
        if (index < 0) return
        const targets = mode === "after" ? workspace.tabs.slice(index + 1)
                      : mode === "others" ? workspace.tabs.filter(tab => tab.id !== id) : workspace.tabs
        closeTabs(targets.map(tab => tab.id))
    }
    function restoreTab() {
        if (!workspace) return
        const closed = recentlyClosed[workspace.id] || []
        if (!closed.length) { notify("В этом пространстве нет закрытых вкладок для восстановления."); return }
        const tab = closed[0]
        recentlyClosed = Object.assign({}, recentlyClosed, {[workspace.id]: closed.slice(1)})
        workspace.tabs.push(tab)
        selectTab(tab.id)
    }
    function moveTab(id, destination) {
        const index = workspace.tabs.findIndex(tab => tab.id === id)
        if (index < 0 || destination >= workspace.tabs.length || index === destination) return
        const tab = workspace.tabs.splice(index, 1)[0]
        workspace.tabs.splice(destination, 0, tab)
        changed()
    }
    function splitWith(id) {
        if (!workspace) return
        const existing = workspace.split
        const active = workspace.active
        if (!id && existing.length) {
            workspace.split = []
        } else {
            if (!id || id === active) {
                const alternate = workspace.tabs.find(tab => tab.id !== active && !existing.includes(tab.id))
                if (alternate) id = alternate.id
                else {
                    const tab = blank("")
                    workspace.tabs.push(tab)
                    id = tab.id
                }
            }
            if (existing.includes(id)) return
            workspace.split = existing.length >= 3 ? [existing[0], existing[1], id]
                : existing.length ? existing.concat([id]) : [active, id]
            if (!workspace.split.includes(active)) workspace.active = id
        }
        changed()
        Qt.callLater(deck.sync)
    }
    function focusAddress(id) {
        selectTab(id)
        toolbar.focusAddress()
    }
    function navigate(id, input) {
        if (externalProfile) {
            notify("Откройте окно этого профиля, чтобы использовать его прокси.")
            return
        }
        const target = core.navigate(input, state.searchEngine || "")
        if (!target) {
            if (input.trim()) notify("Поддерживаются только веб-адреса HTTP и HTTPS.")
            return
        }
        const tab = workspace ? workspace.tabs.find(item => item.id === id) : null
        if (!tab) return
        selectTab(id)
        const view = deck.ensure(tab, profile).web
        if (target === view.url.toString()) view.reload()
        else view.url = target
        view.forceActiveFocus()
    }
    function followNewWindow(opener, request) {
        let space = owningWorkspace(opener.tabId) || workspace
        if (!space) return false
        if (request.destination === WebEngineNewWindowRequest.InNewWindow ||
            request.destination === WebEngineNewWindowRequest.InNewDialog) {
            if (deck.openPopup(opener, request)) return true
        }
        const activate = request.destination !== WebEngineNewWindowRequest.InNewBackgroundTab
        const targetUrl = request.requestedUrl ? request.requestedUrl.toString() : ""
        const id = newTab(targetUrl, activate)
        const tab = space.tabs.find(item => item.id === id)
        if (!tab) return false
        const destView = deck.ensure(tab, profile).web
        request.openIn(destView)
        return true
    }
    function owningWorkspace(id) {
        return (state.workspaces || []).find(item => item.tabs.some(tab => tab.id === id))
    }
    function updateTab(id, url, title, icon) {
        const owner = owningWorkspace(id)
        if (!owner) return
        const tab = owner.tabs.find(item => item.id === id)
        if (!tab) return
        const name = title || core.host(url) || url
        let changedAny = false
        if (tab.url !== url) { tab.url = url; changedAny = true }
        if (tab.title !== name) { tab.title = name; changedAny = true }
        if (icon !== undefined) {
            const iconStr = icon ? icon.toString() : ""
            if (tab.icon !== iconStr) { tab.icon = iconStr; changedAny = true }
        }
        if (changedAny) changed()
    }
    function recordVisit(id, url, title) {
        const owner = owningWorkspace(id)
        if (!owner || !state.rememberHistory) return
        const tab = {id: core.newId(), url, title: title || core.host(url) || url}
        owner.history = [tab].concat(owner.history.filter(item => item.url !== url)).slice(0, 150)
        changed()
    }
    function setHistory(enabled) {
        if (!enabled) {
            for (const item of state.workspaces) item.history = []
        }
        setSetting("rememberHistory", enabled)
    }
    function confirmClearHistory() {
        const selected = workspace.id
        confirm("Очистить историю?", "Будет удалена история Wallfor в пространстве «" + workspace.name + "».",
                "Очистить", () => {
            const target = state.workspaces.find(space => space.id === selected)
            if (target) { target.history = []; changed() }
        })
    }
    function confirm(title, details, verb, callback) {
        confirmation.title = title
        confirmation.message = details
        confirmation.acceptText = verb
        confirmation.callback = callback
        confirmation.open()
    }
    function askCredential(view, request) {
        if (!view.visible || !workspace || !workspace.tabs.some(tab => tab.id === view.tabId)) return
        if (credential || confirmation.opened || waitingDownload || namer.opened || tabSearch.opened || sectionPicker.opened) {
            view.decision(request.id, false)
            return
        }
        credential = {view, id: request.id, origin: request.origin, type: request.type}
        credentialDialog.message = "Разрешить ввод " + request.type + " на сайте " + request.origin + "?"
        credentialDialog.open()
    }
    function finishCredential(accepted) {
        if (!credential) return
        const pending = credential
        credential = null
        const view = pending.view
        if (!view || !view.visible) return
        const matchingSite = core.origin(view.url) === pending.origin
        view.decision(pending.id, accepted && matchingSite)
        addEvent(accepted && matchingSite ? "Ввод разрешён" : "Ввод отменён", core.host(pending.origin), "")
    }
    function cancelCredential(view) {
        if (credential && credential.view === view) {
            credential = null
            credentialDialog.close()
        }
    }
    function requestDownload(download) {
        if (!download) return
        const defaultDir = state.downloadDirectory || core.defaultDownloadDirectory()
        const defaultName = download.downloadFileName || "download"

        if (state.askDownloadPath) {
            saveAsDialog.pendingDownload = download
            saveAsDialog.currentFolder = core.pathToUrl(defaultDir)
            saveAsDialog.currentFile = core.pathToUrl(defaultDir + "/" + defaultName)
            saveAsDialog.open()
        } else {
            download.downloadDirectory = defaultDir
            startDownloadRecord(download)
        }
    }

    function startDownloadRecord(download) {
        const record = {id: core.newId(), name: download.downloadFileName, status: "Загрузка…",
                        directory: download.downloadDirectory}
        downloadList = [record].concat(downloadList).slice(0, 100)
        download.stateChanged.connect(() => {
            if (download.state === WebEngineDownloadRequest.DownloadCompleted) record.status = "Завершена"
            else if (download.state === WebEngineDownloadRequest.DownloadCancelled) record.status = "Отменена"
            else if (download.state === WebEngineDownloadRequest.DownloadInterrupted) record.status = "Прервана"
            record.name = download.downloadFileName
            downloadList = downloadList.slice()
        })
        download.accept()
        notify("Скачивание файла «" + download.downloadFileName + "»")
    }
    function addEvent(title, detail, tone) {
        events = [{title, detail, tone, time: Qt.formatTime(new Date(), "HH:mm")}].concat(events).slice(0, 30)
    }
    function notify(text) {
        message = text
        toastTimer.restart()
    }
    function openTrafficInspector() {
        if (!localDevToolsAvailable || !activeBrowser || !activeBrowser.isWeb) return
        trafficInspector.target = activeBrowser
        trafficInspector.open()
    }
    function openTabSearch() { tabSearch.open() }
    function searchTabs(query) {
        const needle = query.toLowerCase()
        const result = []
        for (const space of state.workspaces || []) {
            for (const tab of space.tabs) {
                if ((tab.title + " " + tab.url).toLowerCase().includes(needle))
                    result.push({workspace: space.id, label: space.name, tab})
            }
        }
        return result
    }

    Component.onCompleted: {
        state = JSON.parse(JSON.stringify(core.load()))
        core.refresh()
        if (core.initialUrl && core.initialUrl !== "") {
            newTab(core.initialUrl, true)
        }
        Qt.callLater(deck.sync)
    }
    onClosing: {
        core.embeddedWindows.detach()
        if (state.version && core.storageWritable) core.save(state)
    }
    Connections {
        target: core
        function onModeSwitchReady() { wallfor.close() }
        function onModeSwitchFailed(message) { wallfor.notify(message) }
        function onExternalUrlRequested(url) {
            if (url && url !== "") {
                wallfor.newTab(url, true)
                if (wallfor.windowState === Qt.WindowMinimized)
                    wallfor.showNormal()
                wallfor.raise()
                wallfor.requestActivate()
            }
        }
    }
    Timer { id: saveTimer; interval: 260; onTriggered: if (core.storageWritable) core.save(wallfor.state) }
    Timer { id: toastTimer; interval: 4400; onTriggered: wallfor.message = "" }
    Timer {
        interval: core.audit.refreshInterval || 30000
        running: true
        repeat: true
        onTriggered: core.refresh()
    }

    Shortcut { sequence: "Escape"; enabled: !!wallfor.fullscreenPage; onActivated: wallfor.exitPageFullscreen() }
    Shortcut { sequence: "Ctrl+K"; onActivated: wallfor.openSectionPicker() }
    Shortcut { sequence: "Ctrl+L"; onActivated: toolbar.focusAddress() }
    Shortcut { sequence: "Ctrl+T"; onActivated: wallfor.openBlankTab() }
    Shortcut {
        sequence: "Ctrl+W"
        onActivated: {
            if (!deck.closeTopPopup() && wallfor.workspace) wallfor.closeTab(wallfor.workspace.active)
        }
    }
    Shortcut { sequence: "Ctrl+Shift+T"; onActivated: wallfor.restoreTab() }
    Shortcut { sequence: "Ctrl+B"; onActivated: wallfor.toggleSidebar() }
    Shortcut { sequence: "Ctrl+Shift+F"; onActivated: wallfor.openTabSearch() }
    Shortcut { sequence: "Ctrl+Shift+S"; onActivated: wallfor.splitWith("") }
    Shortcut { sequence: "Ctrl+H"; onActivated: wallfor.togglePanel("history") }
    Shortcut { sequence: "Ctrl+J"; onActivated: wallfor.togglePanel("downloads") }
    Shortcut { sequence: "Ctrl+R"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.reload() }
    Shortcut { sequence: "Ctrl+Shift+R"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.reloadAndBypassCache() }
    Shortcut { sequence: "Ctrl+F5"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.reloadAndBypassCache() }
    Shortcut { sequence: "Ctrl+F"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.openFindBar() }
    Shortcut { sequence: "Ctrl+="; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.zoomIn() }
    Shortcut { sequence: "Ctrl++"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.zoomIn() }
    Shortcut { sequence: "Ctrl+-"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.zoomOut() }
    Shortcut { sequence: "Ctrl+0"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.isWeb) wallfor.activeBrowser.zoomReset() }
    Shortcut { sequence: "F12"; onActivated: wallfor.openTrafficInspector() }
    Shortcut { sequence: "Ctrl+Shift+I"; onActivated: wallfor.openTrafficInspector() }
    Shortcut { sequence: "Ctrl+Tab"; onActivated: wallfor.nextTab(1) }
    Shortcut { sequence: "Ctrl+Shift+Tab"; onActivated: wallfor.nextTab(-1) }
    Shortcut { sequence: "Alt+Left"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.canGoBack) wallfor.activeBrowser.goBack() }
    Shortcut { sequence: "Alt+Right"; onActivated: if (wallfor.activeBrowser && wallfor.activeBrowser.canGoForward) wallfor.activeBrowser.goForward() }
    Repeater {
        model: 9
        delegate: Item {
            Shortcut {
                sequence: "Ctrl+" + (modelData + 1)
                onActivated: {
                    if (!wallfor.workspace || !wallfor.workspace.tabs.length) return
                    if (modelData === 8) wallfor.selectTab(wallfor.workspace.tabs[wallfor.workspace.tabs.length - 1].id)
                    else if (modelData < wallfor.workspace.tabs.length) wallfor.selectTab(wallfor.workspace.tabs[modelData].id)
                }
            }
        }
    }

    SiteControls { id: siteControls; app: wallfor; deck: deck }
    Item { id: profileStore }
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        AppHeader { visible: !wallfor.fullscreenPage; Layout.fillWidth: true; app: wallfor }
        Rectangle {
            visible: !wallfor.fullscreenPage && (wallfor.state.horizontalTabs === true || wallfor.state.sidebar === false)
            Layout.fillWidth: true
            implicitHeight: 36
            color: Theme.shell
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 8
                anchors.rightMargin: 8
                spacing: 4
                WorkspaceTabs { Layout.fillWidth: true; app: wallfor; horizontal: true }
                ToolAction {
                    iconName: "plus"
                    tip: "Новая вкладка · Ctrl+T"
                    implicitWidth: 26
                    implicitHeight: 26
                    onClicked: wallfor.openBlankTab()
                }
            }
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.line }
        }
        BrowserToolbar { id: toolbar; visible: !wallfor.fullscreenPage; enabled: !wallfor.externalProfile; Layout.fillWidth: true; app: wallfor }
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0
            AppSidebar {
                visible: !wallfor.fullscreenPage && wallfor.state.sidebar === true
                Layout.preferredWidth: wallfor.width < 1020 ? 185 : 216
                Layout.fillHeight: true
                app: wallfor
            }
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.minimumWidth: 310
                spacing: 0
                Rectangle {
                    Layout.fillWidth: true
                    visible: !wallfor.warningBannerDismissed && !wallfor.fullscreenPage
                             && (wallfor.twitchCodecMissing || !!wallfor.activeBrowser?.failure)
                    implicitHeight: 38
                    color: Theme.warnSurface
                    border.color: Theme.line
                    border.width: 1
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 8
                        spacing: 8
                        Icon {
                            name: "warning"
                            width: 15; height: 15
                            ink: Theme.warn
                        }
                        Text {
                            Layout.fillWidth: true
                            verticalAlignment: Text.AlignVCenter
                            text: wallfor.activeBrowser?.failure
                                  || (wallfor.twitchCodecMissing ? "В этой сборке Qt WebEngine недоступен декодер H.264." : "")
                            elide: Text.ElideRight; color: Theme.warn; font.family: Theme.family; font.pixelSize: 12
                        }
                        ToolAction {
                            visible: !!wallfor.activeBrowser?.pendingCertificateError
                            text: "Игнорировать"
                            outlined: true
                            ink: Theme.warn
                            onClicked: if (wallfor.activeBrowser) wallfor.activeBrowser.acceptCertificateError()
                        }
                        ToolAction {
                            text: "Повторить"
                            outlined: true
                            onClicked: if (wallfor.activeBrowser) wallfor.activeBrowser.reload()
                        }
                        ToolAction {
                            iconName: "close"
                            tip: "Скрыть уведомление"
                            implicitWidth: 26
                            implicitHeight: 26
                            onClicked: wallfor.warningBannerDismissed = true
                        }
                    }
                }
                SplitView {
                    id: workspaceSplit
                    visible: !wallfor.externalProfile
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    readonly property bool stacked: width < 720
                    orientation: stacked ? Qt.Vertical : Qt.Horizontal

                    handle: Rectangle {
                        implicitWidth: 9
                        implicitHeight: 9
                        color: SplitHandle.pressed ? Theme.accentPressed
                             : SplitHandle.hovered ? Theme.hover : Theme.shell

                        Rectangle {
                            anchors.centerIn: parent
                            width: workspaceSplit.stacked ? 24 : 2
                            height: workspaceSplit.stacked ? 2 : 24
                            radius: 1
                            color: parent.SplitHandle.pressed || parent.SplitHandle.hovered ? Theme.accent : Theme.muted
                        }
                    }

                    BrowserView {
                        id: deck
                        app: wallfor
                        profileOwner: profileStore
                        SplitView.fillWidth: true
                        SplitView.fillHeight: true
                        SplitView.minimumWidth: embeddedPane.visible && !workspaceSplit.stacked ? 360 : 0
                        SplitView.minimumHeight: embeddedPane.visible && workspaceSplit.stacked ? 155 : 0
                    }
                    EmbeddedAppPane {
                        id: embeddedPane
                        visible: !wallfor.fullscreenPage && wallfor.hasEmbeddedApp && !wallfor.embeddedAppCollapsed
                        applicationWindow: core.embeddedWindows.window
                        title: core.embeddedWindows.title
                        SplitView.preferredWidth: Math.round(workspaceSplit.width * 0.39)
                        SplitView.preferredHeight: Math.round(workspaceSplit.height * 0.40)
                        SplitView.minimumWidth: 290
                        SplitView.minimumHeight: 135
                        onHideRequested: wallfor.embeddedAppCollapsed = true
                    }
                }
                Item {
                    visible: wallfor.externalProfile
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 9
                        DetailRow {
                            Layout.preferredWidth: Math.min(360, parent.parent.width - 30)
                            title: "Профиль с прокси"
                            detail: wallfor.profile ? wallfor.profile.proxy : ""
                            iconName: "network"
                        }
                        ToolAction {
                            text: "Открыть окно профиля"
                            outlined: true
                            onClicked: wallfor.openProxyProfile(wallfor.profile.id)
                        }
                    }
                }
            }
            BrowserSidePanel {
                visible: !wallfor.fullscreenPage && wallfor.panel !== ""
                Layout.preferredWidth: wallfor.width < 1100 ? 320 : 380
                Layout.minimumWidth: 300
                Layout.fillHeight: true
                app: wallfor
            }
        }
    }

    Rectangle {
        visible: wallfor.message !== ""
        z: 5
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom; anchors.bottomMargin: 47
        width: Math.min(parent.width - 32, toast.implicitWidth + 26)
        height: toast.implicitHeight + 20
        color: Theme.raised; border.color: Theme.line; radius: Theme.radius
        Text {
            id: toast
            anchors.centerIn: parent
            width: parent.width - 26
            text: wallfor.message
            textFormat: Text.PlainText
            color: Theme.text; wrapMode: Text.Wrap; font.family: Theme.family; font.pixelSize: 13
        }
    }

    SectionPicker { id: sectionPicker; app: wallfor }
    TrafficInspector { id: trafficInspector }
    DesktopWindows { id: desktopWindows }
    ChromiumProfileDialog {
        id: profileSettings
        onSaved: (id, settings) => wallfor.saveBrowserProfile(id, settings)
    }
    NameDialog {
        id: namer
        onCreated: (name, temporary) => profile ? wallfor.createProfile(name, temporary) : wallfor.createWorkspace(name)
    }
    ConfirmAction {
        id: confirmation
        property var callback
        onAccepted: if (callback) callback()
    }
    ConfirmAction {
        id: credentialDialog
        title: "Проверьте адрес сайта"
        acceptText: "Разрешить ввод"
        onAccepted: wallfor.finishCredential(true)
        onRejected: wallfor.finishCredential(false)
    }
    ConfirmAction {
        id: downloadDialog
        title: "Скачать файл?"
        acceptText: "Скачать"
        onAccepted: wallfor.finishDownload(true)
        onRejected: wallfor.finishDownload(false)
    }
    FileDialog {
        id: saveAsDialog
        title: "Сохранить файл как…"
        fileMode: FileDialog.SaveFile
        property var pendingDownload: null
        onAccepted: {
            if (pendingDownload) {
                const chosenPath = core.localPath(selectedFile)
                const parts = core.splitPath(chosenPath)
                pendingDownload.downloadDirectory = parts.directory
                pendingDownload.downloadFileName = parts.fileName
                wallfor.startDownloadRecord(pendingDownload)
                pendingDownload = null
            }
        }
        onRejected: {
            if (pendingDownload) {
                pendingDownload.cancel()
                pendingDownload = null
            }
        }
    }
    FolderDialog {
        id: downloadFolderDialog
        title: "Выберите папку для загрузок"
        currentFolder: core.pathToUrl(wallfor.state.downloadDirectory || core.defaultDownloadDirectory())
        onAccepted: {
            const chosen = core.localPath(selectedFolder)
            if (chosen) wallfor.setSetting("downloadDirectory", chosen)
        }
    }
    TorCircuitDialog {
        id: torCircuitDialog
    }
    function chooseDownloadFolder() {
        downloadFolderDialog.open()
    }
    function openTorCircuit() {
        torCircuitDialog.activeBrowser = activeBrowser
        torCircuitDialog.open()
    }
    function reloadActiveTabs() {
        if (!workspace) return
        for (const tab of workspace.tabs) {
            const view = deck.browser(tab.id)
            if (view && view.isWeb) view.reload()
        }
    }
    Dialog {
        id: tabSearch
        modal: true
        width: Math.min(540, parent.width - 32)
        anchors.centerIn: parent
        padding: 15
        closePolicy: Popup.CloseOnEscape
        background: Rectangle { color: Theme.surface; border.color: Theme.line; radius: 9 }
        Overlay.modal: Rectangle { color: "#990c0e11" }
        onOpened: { filter.clear(); filter.forceActiveFocus() }
        contentItem: ColumnLayout {
            TextField {
                id: filter
                Layout.fillWidth: true
                implicitHeight: 38
                placeholderText: "Найти открытую вкладку"
                placeholderTextColor: Theme.muted
                color: Theme.text
                selectByMouse: true
                background: Rectangle { radius: Theme.radius; color: Theme.canvas; border.color: Theme.accent }
                onAccepted: if (matches.count) matches.itemAtIndex(0).activate()
            }
            Text {
                visible: !matches.count
                text: "Вкладок не найдено"
                color: Theme.muted
                font.pixelSize: 12
            }
            ListView {
                id: matches
                Layout.fillWidth: true
                Layout.preferredHeight: Math.min(260, contentHeight)
                clip: true
                spacing: 4
                model: wallfor.searchTabs(filter.text)
                delegate: ToolAction {
                    required property var modelData
                    function activate() {
                        wallfor.selectWorkspace(modelData.workspace)
                        wallfor.selectTab(modelData.tab.id)
                        tabSearch.close()
                    }
                    width: matches.width
                    leading: true
                    iconName: "tab"
                    text: (modelData.tab.title + " · " + modelData.label).slice(0, 58)
                    onClicked: activate()
                }
            }
        }
    }
}
