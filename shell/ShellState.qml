// SPDX-License-Identifier: GPL-3.0-or-later
// What is open, where and since when. Every panel reads its state from here, and
// keyboard shortcuts, the bar and the dock change it only through these functions.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: store

    readonly property var keysPopups: ["panel", "startMenu", "spotlight", "shortcuts", "app", "calendar", "dockMenu", "tray", "privacy", "recording", "clipboard", "displays", "captureBar", "session"]
    property var popups: ({
        panel: { isOpen: false, live: false, screenName: "" },
        startMenu: { isOpen: false, live: false, screenName: "" },
        spotlight: { isOpen: false, live: false, screenName: "" },
        shortcuts: { isOpen: false, live: false, screenName: "" },
        app: { isOpen: false, live: false, screenName: "" },
        calendar: { isOpen: false, live: false, screenName: "" },
        dockMenu: { isOpen: false, live: false, screenName: "" },
        tray: { isOpen: false, live: false, screenName: "" },
        privacy: { isOpen: false, live: false, screenName: "" },
        recording: { isOpen: false, live: false, screenName: "" },
        clipboard: { isOpen: false, live: false, screenName: "" },
        displays: { isOpen: false, live: false, screenName: "" },
        captureBar: { isOpen: false, live: false, screenName: "" },
        session: { isOpen: false, live: false, screenName: "" }
    })

    property var rightGaps: ({})
    function reserveRight(keyName, screenName, boxWidth) {
        if (boxWidth <= 0 && rightGaps[keyName] === undefined)
            return
        var updated = Object.assign({}, rightGaps)
        if (boxWidth > 0)
            updated[keyName] = { screenName: screenName, boxWidth: boxWidth }
        else
            delete updated[keyName]
        rightGaps = updated
    }
    function rightGap(screenName) {
        var larger = 0
        for (var k in rightGaps)
            if (rightGaps[k].screenName === screenName)
                larger = Math.max(larger, rightGaps[k].boxWidth)
        return larger
    }

    property var barButtons: ({})
    function annotateButton(label, outputName, item) {
        var updated = Object.assign({}, barButtons)
        updated[label + ":" + outputName] = item
        barButtons = updated
    }
    function barButton(label, outputName) {
        return barButtons[label + ":" + outputName] || null
    }

    function thisOpen(keyName) {
        var e = popups[keyName]
        return e ? e.isOpen : false
    }
    function openPopup(keyName, p) {
        var current = popups[keyName]
        if (!current)
            return
        if (!current.isOpen)
            Sounds.playSound("panel_open")
        dockFocused = false
        closeDockHover(true)
        var updated = {}
        for (var i = 0; i < keysPopups.length; i++) {
            var k = keysPopups[i]
            var prev = popups[k]
            if (k === keyName) {
                updated[k] = { isOpen: true, live: true, screenName: p }
            } else {
                updated[k] = { isOpen: false, live: prev.live, screenName: prev.screenName }
            }
        }
        popups = updated
    }
    function closePopup(keyName, silent) {
        var current = popups[keyName]
        if (!current)
            return
        if (current.isOpen && !silent)
            Sounds.playSound("panel_close")
        if (keyName === "calendar")
            calendarFocusHistory = false
        if (!current.isOpen)
            return
        var updated = Object.assign({}, popups)
        updated[keyName] = { isOpen: false, live: current.live, screenName: current.screenName }
        popups = updated
    }
    function endClosing(keyName) {
        var current = popups[keyName]
        if (!current || current.isOpen || !current.live)
            return
        var updated = Object.assign({}, popups)
        updated[keyName] = { isOpen: false, live: false, screenName: current.screenName }
        popups = updated
        tidyUp.restart()
        if (keyName === "captureBar" && capturePending !== "")
            captureTimer.restart()
    }
    // A closed panel leaves several megabytes of JavaScript behind. Collect them
    // once, when nothing has been opened for a while.
    Timer {
        id: tidyUp
        interval: 3000
        onTriggered: {
            for (var k in store.popups)
                if (store.popups[k].live)
                    return
            gc()
        }
    }
    onSettingsOpenChanged: if (!settingsOpen) tidyUp.restart()
    function closeAllPopups(silent) {
        var anyOne = false
        var updated = {}
        for (var i = 0; i < keysPopups.length; i++) {
            var k = keysPopups[i]
            var prev = popups[k]
            if (prev.isOpen)
                anyOne = true
            updated[k] = { isOpen: false, live: prev.live, screenName: prev.screenName }
        }
        if (anyOne && !silent)
            Sounds.playSound("panel_close")
        calendarFocusHistory = false
        if (anyOne)
            popups = updated
    }

    readonly property bool panelOpen: popups.panel.isOpen
    readonly property bool panelLive: popups.panel.live
    property string subview: ""
    readonly property string screenName: popups.panel.screenName

    function open(sub, p) {
        subview = sub
        openPopup("panel", p)
    }

    function toggleControl(p) {
        if (panelOpen && screenName === p)
            close()
        else
            open("", p)
    }
    function close() {
        closePopup("panel")
    }

    property bool settingsOpen: false
    property int settingsSection: 0
    property string settingsQuery: ""
    property int settingsRequests: 0
    readonly property var settingsSections: ["looks", "displays", "network", "input", "desktop", "sound", "energy", "clipboard", "apps", "about"]
    function openSettings(section) {
        closeAllPopups(true)
        var i = settingsSections.indexOf(section)
        settingsQuery = ""
        settingsSection = i >= 0 ? i : 0
        settingsRequests++
        settingsOpen = true
    }
    function closeSettings() {
        settingsOpen = false
    }
    function normalize(t) {
        return String(t || "").toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "")
    }

    function settingMatches(keywords, synonyms) {
        var q = normalize(settingsQuery).trim()
        if (q === "")
            return true
        return normalize(synonyms).indexOf(q) >= 0
            || keywords.some(k => normalize(I18n.both(k)).indexOf(q) >= 0)
    }

    readonly property bool startOpen: popups.startMenu.isOpen
    readonly property bool startLive: popups.startMenu.live
    readonly property string startScreen: popups.startMenu.screenName
    function pressStart(p) {
        if (startOpen && startScreen === p) {
            closeStart()
            return
        }
        openPopup("startMenu", p)
    }
    function closeStart(silent) {
        closePopup("startMenu", silent)
    }

    readonly property bool spotlightOpen: popups.spotlight.isOpen
    readonly property bool spotlightLive: popups.spotlight.live
    readonly property string spotlightScreen: popups.spotlight.screenName
    property string spotlightRequest: ""
    property int spotlightRequests: 0
    function openSpotlight(p, request) {
        spotlightRequest = request || ""
        spotlightRequests++
        openPopup("spotlight", p)
    }

    function setSpotlightMode(request) {
        var c = String(request || "").charAt(0)
        return c === "?" || c === ":" ? c : ""
    }
    function toggleSpotlight(p, request) {
        if (spotlightOpen && spotlightScreen === p
                && setSpotlightMode(spotlightRequest) === setSpotlightMode(request)) {
            closeSpotlight()
            return
        }
        openSpotlight(p, request)
    }
    function closeSpotlight(silent) {
        closePopup("spotlight", silent)
    }

    readonly property bool shortcutsOpen: popups.shortcuts.isOpen
    readonly property bool shortcutsLive: popups.shortcuts.live
    readonly property string shortcutsScreen: popups.shortcuts.screenName
    property int shortcutsRequests: 0
    function openShortcuts(p) {
        shortcutsRequests++
        openPopup("shortcuts", p)
    }
    readonly property bool sessionLive: popups.session.live
    readonly property string sessionScreen: popups.session.screenName
    function toggleSession(p) {
        if (popups.session.isOpen)
            closePopup("session")
        else
            openPopup("session", p)
    }

    function toggleShortcuts(p) {
        if (shortcutsOpen && shortcutsScreen === p)
            closeShortcuts()
        else
            openShortcuts(p)
    }
    function closeShortcuts(silent) {
        closePopup("shortcuts", silent)
    }

    readonly property bool appOpen: popups.app.isOpen
    readonly property bool appLive: popups.app.live
    readonly property string appScreen: popups.app.screenName
    property real appX: 0
    function pressApp(p, x) {
        if (appOpen && appScreen === p) {
            closeApp()
            return
        }
        appX = x
        openPopup("app", p)
    }
    function closeApp(silent) {
        closePopup("app", silent)
    }

    readonly property bool calendarOpen: popups.calendar.isOpen
    readonly property bool calendarLive: popups.calendar.live
    readonly property string calendarScreen: popups.calendar.screenName
    property bool calendarFocusHistory: false
    property int calendarHistoryRequests: 0
    function pressCalendar(p) {
        if (calendarOpen && calendarScreen === p) {
            closeCalendar()
            return
        }
        calendarFocusHistory = false
        openPopup("calendar", p)
    }

    function toggleNotifications(p) {
        if (calendarOpen && calendarScreen === p && calendarFocusHistory) {
            closeCalendar()
            return
        }
        calendarFocusHistory = true
        calendarHistoryRequests++
        openPopup("calendar", p)
    }
    function closeCalendar(silent) {
        closePopup("calendar", silent)
    }

    property bool dockFocused: false
    property string dockScreen: ""
    function focusDock(p) {
        if (dockFocused && dockScreen === p) {
            releaseDockFocus()
            return
        }
        closeAllPopups(true)
        dockScreen = p
        dockFocused = true
    }
    function releaseDockFocus() {
        dockFocused = false
    }

    readonly property bool dockMenuOpen: popups.dockMenu.isOpen
    readonly property bool dockMenuLive: popups.dockMenu.live
    readonly property string dockMenuScreen: popups.dockMenu.screenName
    property var dockMenuApp: null
    property real dockMenuX: 0
    property real dockMenuY: -1
    function openDockMenu(p, app, x, y) {
        var py = y === undefined ? -1 : y
        if (dockMenuOpen && dockMenuScreen === p && dockMenuApp && app && dockMenuApp.keyName === app.keyName) {
            closeDockMenu()
            return
        }
        dockMenuApp = app
        dockMenuX = x
        dockMenuY = py
        openPopup("dockMenu", p)
    }
    function closeDockMenu(silent) {
        closePopup("dockMenu", silent)
    }

    readonly property bool trayOpen: popups.tray.isOpen
    readonly property bool trayLive: popups.tray.live
    readonly property string trayScreen: popups.tray.screenName
    property real trayX: 0
    function pressTray(p, x) {
        if (trayOpen && trayScreen === p) {
            closePopup("tray")
            return
        }
        trayX = x
        openPopup("tray", p)
    }
    function closeTray(silent) {
        closePopup("tray", silent)
    }

    readonly property bool privacyOpen: popups.privacy.isOpen
    readonly property bool privacyLive: popups.privacy.live
    readonly property string privacyScreen: popups.privacy.screenName
    property real privacyX: 0

    function openPrivacy(p) {
        var chip = barButton("privacy", p)
        pressPrivacy(p, chip ? chip.mapToItem(null, chip.width / 2, 0).x : 100000)
    }
    function pressPrivacy(p, x) {
        if (!Privacy.inUse)
            return
        if (privacyOpen && privacyScreen === p) {
            closePopup("privacy")
            return
        }
        privacyX = x
        openPopup("privacy", p)
    }
    function closePrivacy(silent) {
        closePopup("privacy", silent)
    }

    readonly property bool recordingOpen: popups.recording.isOpen
    readonly property bool recordingLive: popups.recording.live
    readonly property string recordingScreen: popups.recording.screenName
    function openRecording(p) {
        openPopup("recording", p)
    }
    function toggleRecording(p) {
        if (recordingOpen && recordingScreen === p)
            closePopup("recording")
        else
            openPopup("recording", p)
    }
    function closeRecording(silent) {
        closePopup("recording", silent)
    }

    property int prefMode: 0
    property bool preferSystemAudio: false
    property bool preferMicrophoneAudio: false

    property bool isRecording: false
    property real grabOffset: 0
    property int grabWatchdog: 0
    property int grabPid: 0
    property string grabFile: ""
    function readRecording(txt) {
        var o = null
        try {
            o = JSON.parse(txt)
        } catch (e) {
            o = null
        }

        grabWatchdog = o && Number(o.watchdog) > 0 ? Number(o.watchdog) : 0
        if (o && o.isActive === true && Number(o.startEpoch) > 0) {
            grabOffset = Number(o.startEpoch)
            grabFile = String(o.fileName || "")
            grabPid = Number(o.pid) > 0 ? Number(o.pid) : 0
            isRecording = true
        } else {
            isRecording = false
            grabFile = ""
            grabPid = 0
        }
    }
    function reloadRecording() {
        recordingFile.reload()
    }
    FileView {
        id: recordingFile
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/lucent-recording.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: store.readRecording(text())
        onLoadFailed: store.readRecording("")
    }

    property var _queueClipboard: []
    readonly property bool clipboardBusy: clipboardRunner.running || _queueClipboard.length > 0
    signal clipboardActionEnded()
    function enqueueClipboard(args) {
        var c = _queueClipboard.slice()
        c.push(args)
        _queueClipboard = c
        _nextClipboard()
    }
    function _nextClipboard() {
        if (clipboardRunner.running || _queueClipboard.length === 0)
            return
        var c = _queueClipboard.slice()
        var args = c.shift()
        _queueClipboard = c
        clipboardRunner.command = [Paths.lucentClipboard].concat(args)
        clipboardRunner.running = true
    }
    Process {
        id: clipboardRunner
        onRunningChanged: {
            if (running || store._destroying)
                return
            if (store._queueClipboard.length > 0)
                store._nextClipboard()
            else
                store.clipboardActionEnded()
        }
    }

    function beginRecording() {
        var audio = preferSystemAudio && preferMicrophoneAudio ? "both" : (preferSystemAudio ? "system" : (preferMicrophoneAudio ? "mic" : "none"))
        launch([Paths.lucentRecord, "start", "--mode", prefMode === 1 ? "region" : "screen", "--audio", audio, "--delay", "1"])
    }
    function stopRecording() {
        launch([Paths.lucentRecord, "stop"])
    }
    function annotateCapture() {
        Launcher.open([Paths.lucentAnnotateCapture, "region"], "", "Satty")
    }

    property string choosingWho: ""
    property string choosingWindow: ""
    readonly property bool captureBarLive: popups.captureBar.live
    readonly property string captureBarScreen: popups.captureBar.screenName
    property string capturePending: ""
    function toggleCaptureBar(p) {
        if (popups.captureBar.isOpen && captureBarScreen === p) {
            closePopup("captureBar")
        } else {
            captureTimer.stop()
            capturePending = ""
            openPopup("captureBar", p)
        }
    }
    function chooseCapture(actionName) {
        if (!popups.captureBar.isOpen)
            return
        capturePending = actionName
        closePopup("captureBar", true)
    }

    Timer {
        id: captureTimer
        interval: 120
        onTriggered: {
            var a = store.capturePending
            store.capturePending = ""
            if (a === "record")
                store.openRecording(store.captureBarScreen)
            else if (a === "stop")
                store.stopRecording()
            else if (a !== "")
                store.launch([Paths.capture, a])
        }
    }

    readonly property bool clipboardOpen: popups.clipboard.isOpen
    readonly property bool clipboardLive: popups.clipboard.live
    readonly property string clipboardScreen: popups.clipboard.screenName
    function openClipboard(p) {
        openPopup("clipboard", p)
    }
    function toggleClipboard(p) {
        if (clipboardOpen && clipboardScreen === p)
            closePopup("clipboard")
        else
            openPopup("clipboard", p)
    }
    function closeClipboard(silent) {
        closePopup("clipboard", silent)
    }

    readonly property bool screensOpen: popups.displays.isOpen
    readonly property bool screensLive: popups.displays.live
    readonly property string screensScreen: popups.displays.screenName
    function openScreens(p) {
        openPopup("displays", p)
    }
    function toggleScreens(p) {
        if (screensOpen && screensScreen === p)
            closePopup("displays")
        else
            openScreens(p)
    }
    function closeScreens(silent) {
        closePopup("displays", silent)
    }

    property var dockHoverApp: null
    property real dockHoverX: 0
    property string dockHoverScreen: ""
    property bool dockHoverOpen: false
    property bool dockHoverLive: false
    signal dockHoverOnIcon()
    function openDockHover(p, app, x) {
        if (dockMenuOpen || !app)
            return
        dockHoverClosing.stop()
        dockHoverApp = app
        dockHoverX = x
        dockHoverScreen = p
        dockHoverOpen = true
        dockHoverLive = true
    }
    function closeDockHover(immediately) {
        dockHoverClosing.stop()
        if (immediately) {
            dockHoverOpen = false
            return
        }
        if (dockHoverOpen)
            dockHoverClosing.restart()
    }
    function keepDockHover() {
        dockHoverClosing.stop()
    }
    function endDockHover() {
        if (!dockHoverOpen)
            dockHoverLive = false
    }
    Timer {
        id: dockHoverClosing
        interval: 320
        onTriggered: store.dockHoverOpen = false
    }

    readonly property int maxHistory: 30
    property var history: []
    property int historyRevision: 0
    signal emptyQueue()
    function annotateNotification(n) {
        if (!n || n.transient || (!n.summary && !n.body))
            return -1
        var e = {
            keyName: ++historyRevision,
            app: n.appName || I18n.t("notif.notice"),
            summaryText: n.summary || "",
            bodyText: n.body || "",
            hour: Date.now(),
            critical: n.urgency === 2
        }
        var l = [e].concat(history)
        history = l.length > maxHistory ? l.slice(0, maxHistory) : l
        return e.keyName
    }

    function updateNotification(keyName, n) {
        if (keyName < 0 || !n)
            return
        var l = history.slice()
        for (var i = 0; i < l.length; i++) {
            if (l[i].keyName === keyName) {
                l[i] = Object.assign({}, l[i], { summaryText: n.summary || "", bodyText: n.body || "", hour: Date.now(),
                    critical: n.urgency === 2 })
                history = l
                return
            }
        }
    }
    function removeNotification(keyName) {
        var l = []
        for (var i = 0; i < history.length; i++) {
            if (history[i].keyName !== keyName)
                l.push(history[i])
        }
        history = l
    }
    function clearHistory() {
        history = []
        emptyQueue()
    }

    readonly property var actionsById: ["toggle-window-floating", "fullscreen-window", "close-window", "screenshot-window", "focus-window"]
    function actionWindow(actionName, id) {
        if (id === undefined || id < 0) {
            Quickshell.execDetached([Paths.niri, "msg", "action", actionName])
            return
        }
        if (actionsById.indexOf(actionName) >= 0) {
            Quickshell.execDetached([Paths.niri, "msg", "action", actionName, "--id", String(id)])
            return
        }
        var p = focusStep.createObject(store, {
            command: [Paths.niri, "msg", "action", "focus-window", "--id", String(id)],
            after: [Paths.niri, "msg", "action", actionName]
        })
        p.running = true
    }
    Component {
        id: focusStep
        Process {
            property var after: []
            onExited: (code, status) => {
                if (code === 0)
                    Quickshell.execDetached(after)
                destroy()
            }
        }
    }

    function activeScreen() {
        if (NiriState.outputFocused !== "")
            return NiriState.outputFocused
        var s = Quickshell.screens
        return s.length > 0 ? s[0].name : ""
    }

    readonly property var mainApps: DefaultApps.all

    property bool osdLive: false
    property string osdKind: "volume"
    property int osdBrightness: -1
    property int osdLimit: 0
    property bool osdMicMuted: false
    property string osdText: ""
    property bool osdEmoji: false
    property int osdProfile: 1
    property int osdPreviousProfile: 1
    property int osdRevision: 0
    property string osdScreen: ""
    function _revealOsd(kindName, cap) {
        osdKind = kindName
        osdLimit = cap
        osdScreen = activeScreen()
        osdRevision++
        osdLive = true
    }
    function displayOsd(kindName, val, cap) {
        if (kindName === "mic")
            osdMicMuted = val === 1
        if (kindName === "brightness" && val >= 0) {
            osdBrightness = val
            brightness = val
        }
        _revealOsd(kindName === "brightness" || kindName === "mic" || kindName === "charge" ? kindName : "volume", cap || 0)
    }
    function displayProfile(de, a) {
        osdPreviousProfile = Math.max(0, Math.min(2, de))
        osdProfile = Math.max(0, Math.min(2, a))
        _revealOsd("profile", 0)
    }
    function displayCopied(text, emoji) {
        osdText = String(text)
        osdEmoji = emoji === true
        _revealOsd("didCopy", 0)
    }

    property double previousTrackAt: 0
    function goingBack() {
        previousTrackAt = Date.now()
    }

    property bool captureLive: false
    property string captureFile: ""
    property string captureZone: ""
    property string captureScreen: ""
    function displayCapture(fileName, zone) {
        captureLive = false
        captureFile = String(fileName)
        captureZone = String(zone)
        captureScreen = activeScreen()
        captureLive = true
    }

    function hideCapture() {
        var had = captureLive
        captureLive = false
        return had
    }

    property var docks: ({})
    function setDockAutoHide(outputName, visible) {
        if (docks[outputName] === visible)
            return
        var d = Object.assign({}, docks)
        d[outputName] = visible
        docks = d
    }

    function launch(order) {
        Quickshell.execDetached(order)
    }

    function notifyOsd(kindName, val, cap) {

        if ((kindName === "volume" || kindName === "brightness") && panelOpen && subview === "")
            return
        displayOsd(kindName, val !== undefined ? val : -1, cap)
    }

    property bool savedDoNotDisturb: false
    // Automatic silence while the screen is shared or recorded. It is derived, never
    // saved, so the manual choice comes back untouched when the cast ends.
    property bool dndOnCast: true
    property bool castChosen: false
    readonly property bool casting: isRecording || Privacy.hasDisplays
    readonly property bool castsMuteNotifications: dndOnCast && casting && !castChosen
    onCastingChanged: if (!casting) castChosen = false
    readonly property bool doNotDisturb: savedDoNotDisturb || (Displays.projecting && !Displays.disturbChosen) || castsMuteNotifications
    FileView {
        id: dndOnCastFile
        path: Theme.dirName + "/dnd-on-cast"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: store.dndOnCast = Theme.asFlag(text())
        onLoadFailed: store.dndOnCast = true
    }
    function setDndOnCast(v) {
        dndOnCast = v
        dndOnCastFile.setText(v ? "1\n" : "0\n")
    }
    FileView {
        id: doNotDisturbFile
        path: Theme.dirName + "/no-disturb"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: store.savedDoNotDisturb = Theme.asFlagStrict(text())
        onLoadFailed: store.savedDoNotDisturb = false
    }
    Connections {
        target: Theme
        function onFolderList() {
            doNotDisturbFile.reload()
            dndOnCastFile.reload()
            overrideFile.reload()
        }
    }
    function setDoNotDisturb(v) {
        savedDoNotDisturb = v
        if (casting)
            castChosen = true
        if (Displays.projecting)
            Displays.annotateChoice()
        doNotDisturbFile.setText(v ? "1\n" : "0\n")
    }

    property bool _destroying: false

    property string override: ""
    FileView {
        id: overrideFile
        path: Theme.dirName + "/override"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: store.override = text().trim()
        onLoadFailed: store.override = ""
    }

    readonly property string chosenMode: {
        var parts = override.split(/\s+/)
        if (parts.length >= 2 && parts[0] === Theme.lastStrip && (parts[1] === "day" || parts[1] === "night"))
            return parts[1]
        return "auto"
    }
    function setMode(m) {

        var order = [Paths.lucentMode, m]
        var iconName = panelOpen ? barButton("panel", screenName) : null
        if (iconName) {
            var p = iconName.mapToItem(null, iconName.width / 2, iconName.height / 2)
            order = [Paths.env, "LUCENT_ORIGIN=" + Math.round(p.x) + " " + Math.round(p.y)].concat(order)
        }
        launch(order)
        overrideReloader.restart()
    }
    Timer {
        id: overrideReloader
        interval: 900
        onTriggered: overrideFile.reload()
    }

    AudioBrightness {
        id: audioModule
        onNoticeOsd: (kindName, val, cap) => store.notifyOsd(kindName, val, cap)
    }
    readonly property alias outputName: audioModule.outputName
    readonly property alias volume: audioModule.volume
    readonly property alias muted: audioModule.muted
    readonly property alias entry: audioModule.entry
    readonly property alias microphoneVolume: audioModule.microphoneVolume
    readonly property alias microphoneMuted: audioModule.microphoneMuted
    readonly property alias microphoneUsers: audioModule.microphoneUsers
    readonly property alias microphoneInUse: audioModule.microphoneInUse
    property alias pendingSteps: audioModule.pendingSteps
    property alias brightness: audioModule.brightness
    property alias nightLightOn: audioModule.nightLightOn
    function setVolume(v) { return audioModule.setVolume(v) }
    function toggleMute() { return audioModule.toggleMute() }
    function setMicrophoneVolume(v) { return audioModule.setMicrophoneVolume(v) }
    function toggleMicrophoneMute() { return audioModule.toggleMicrophoneMute() }
    function stepVolume(steps) { return audioModule.stepVolume(steps) }
    function flushVolume() { return audioModule.flushVolume() }
    function readBrightness() { return audioModule.readBrightness() }
    function setBrightness(v) { return audioModule.setBrightness(v) }
    function stepBrightness(steps) { return audioModule.stepBrightness(steps) }
    function setNightLight(v) { return audioModule.setNightLight(v) }

    EnergyState {
        id: powerModule
        onChargerChanged: store.displayOsd("charge", -1)
    }
    readonly property alias batteryDevice: powerModule.batteryDevice
    readonly property alias batteryList: powerModule.batteryList
    readonly property alias upowerState: powerModule.upowerState
    readonly property alias batteryInfo: powerModule.batteryInfo
    readonly property alias pluggedIn: powerModule.pluggedIn
    readonly property alias charging: powerModule.charging
    readonly property alias watts: powerModule.watts
    readonly property alias timeUntilEmpty: powerModule.timeUntilEmpty
    readonly property alias timeUntilFull: powerModule.timeUntilFull
    readonly property alias batteryTimeRemaining: powerModule.batteryTimeRemaining
    readonly property alias batteryPresent: powerModule.batteryPresent
    readonly property alias hasBattery: powerModule.hasBattery
    readonly property alias profileName: powerModule.profileName
    readonly property alias profilesAvailable: powerModule.profilesAvailable
    readonly property alias hasPerformance: powerModule.hasPerformance
    property alias caring: powerModule.caring
    property alias lidMode: powerModule.lidMode
    function formatDuration(seconds) { return powerModule.formatDuration(seconds) }
    function applyLimit() { return powerModule.applyLimit() }
    function setProfile(label) { return powerModule.setProfile(label) }

    readonly property alias network: networkModule
    NetState {
        id: networkModule
        onResumed: {
            Theme.checkPeriod()
            networkModule.readNetwork()
            Agenda.toResumption()
        }
    }
    readonly property alias wifiLevel: networkModule.wifiLevel
    property alias wifi: networkModule.wifi
    property alias ssid: networkModule.ssid
    property alias strength: networkModule.strength
    property alias bt: networkModule.bt
    property alias btConnected: networkModule.btConnected
    function readNetwork() { return networkModule.readNetwork() }

    Component.onDestruction: {
        _destroying = true
        overrideReloader.stop()
        if (clipboardRunner.running) clipboardRunner.running = false
    }
}
