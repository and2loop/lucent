// SPDX-License-Identifier: GPL-3.0-or-later
// External displays: detection, mirroring and extending through lucent-displays.

pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string unit: Quickshell.env("LUCENT_SCREENS_UNIT") || "lucent-displays"
    readonly property string internalPanel: Quickshell.env("LUCENT_PANEL_INTERNAL") || ""
    function isInternal(label) {
        return internalPanel !== "" ? label === internalPanel : /^(eDP-|LVDS|DSI-)/.test(label)
    }

    readonly property var externalLit: Quickshell.screens.map(function (s) { return s.name })
        .filter(function (n) { return !root.isInternal(n) })

    property var payload: null
    readonly property bool wasRead: payload !== null
    readonly property bool available: payload !== null && payload.available === true
    readonly property var external: available ? payload.external : []
    readonly property string mode: available ? payload.mode : ""
    readonly property bool lidClosed: available && payload.lidClosed === true
    readonly property string side: available ? payload.side : "right"

    property real pendingUntil: 0
    property bool duplicating: false
    property string modeWatcher: ""
    property var mirrorsPids: []

    readonly property bool projecting: (modeWatcher === "mirror" || modeWatcher === "external") && externalLit.length > 0

    property bool disturbChosen: false
    function annotateChoice() {
        disturbChosen = true
        choice.setText("1\n")
    }
    FileView {
        id: choice
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/" + root.unit + ".disturb"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.disturbChosen = true
        onLoadFailed: root.disturbChosen = false
    }
    readonly property bool pending: pendingUntil > 0

    property bool _repeat: false
    function refresh() {
        if (request.running)
            _repeat = true
        else
            request.running = true
    }
    Process {
        id: request
        command: [Paths.lucentDisplays, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.payload = JSON.parse(text)
                } catch (e) {
                    root.payload = { available: false }
                }
            }
        }
        onExited: {
            if (root._repeat) {
                root._repeat = false
                Qt.callLater(root.refresh)
            }
        }
    }

    property bool _asking: false
    function readState(text) {
        var o = null
        try {
            o = JSON.parse(text)
        } catch (e) {
            o = null
        }
        duplicating = o !== null && o.mode === "mirror"
        modeWatcher = o !== null && o.mode ? String(o.mode) : ""
        mirrorsPids = o !== null && Array.isArray(o.mirrors) ? o.mirrors.map(Number) : []
        choice.reload()
        var until = o !== null && Number(o.pendingUntil) > Date.now() / 1000 ? Number(o.pendingUntil) : 0
        var fresh = until > 0 && until !== pendingUntil
        pendingUntil = until
        if (fresh)
            _asking = true
        else if (o !== null && Number(o.pendingUntil) === 0)
            _asking = false
        else if (o === null && _asking) {

            _asking = false
            ShellState.closeScreens(true)
        }

        if (fresh && o.external && o.external.length > 0) {
            refresh()
            ShellState.openScreens(o.external[0])
        }
    }
    function refreshAll() {
        fileName.reload()
        choice.reload()
        NiriState.reloadOutputs()
        if (ShellState.screensOpen)
            refresh()
    }
    FileView {
        id: fileName
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/" + root.unit + ".json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.readState(text())
        onLoadFailed: root.readState("")
    }

    function order(args) {
        Quickshell.execDetached([Paths.lucentDisplays].concat(args))
    }
    function choose(updated) {
        order(["mode", updated])
    }
    function confirm() {
        pendingUntil = 0
        _asking = false
        order(["confirm"])
    }
    function revert() {
        pendingUntil = 0
        _asking = false
        order(["revert"])
    }

    property var _previews: []
    function begin() {
        _offerNew()
    }
    function _offerNew() {
        var nowTime = externalLit
        for (var i = 0; i < nowTime.length; i++) {
            if (_previews.indexOf(nowTime[i]) < 0)
                order(["offer", nowTime[i]])
        }
        _previews = nowTime.slice()
    }
    onExternalLitChanged: {
        _offerNew()
        if (ShellState.screensOpen)
            refresh()
    }
}
