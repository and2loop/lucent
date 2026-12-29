// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string path: {
        var f = Quickshell.env("LUCENT_NIRI_CONFIG")
        if (f)
            return String(f)
        var x = Quickshell.env("XDG_CONFIG_HOME")
        return (x ? String(x) : Quickshell.env("HOME") + "/.config") + "/niri/config.kdl"
    }
    property var raw: []
    readonly property var items: raw.map(a => ({ combo: localizedCombo(a.combo), heading: I18n.phrase(a.heading),
        category: I18n.phrase(a.category), keywords: a.keywords + " " + a.heading }))
    property var byAction: ({})

    readonly property var fallbackAction: ({
        "lucent-minimize": "Meta+H",
        "toggle-window-floating": "Meta+Space",
        "fullscreen-window": "Meta+F",
        "maximize-column": "Meta+M",
        "switch-preset-column-width": "Meta+R",
        "center-column": "Meta+Alt+Return",
        "move-column-to-workspace-up": "Meta+Ctrl+Shift+↑",
        "move-column-to-workspace-down": "Meta+Ctrl+Shift+↓",
        "close-window": "Meta+Q",
        "terminal": "Meta+Return",
        "toggle-overview": "Meta+W",
        "lucent-record": "Meta+Ctrl+Shift+R",
        "lucent-clipboard": "Meta+V",
        "lucent-displays": "Meta+P",
        "lucent-annotate-capture": "Meta+Alt+S"
    })
    function localizedCombo(combo) {
        return String(combo).split("+").map(t => I18n.phrase(t)).join("+")
    }
    function comboOf(keyName) {
        if (byAction && byAction[keyName])
            return localizedCombo(byAction[keyName])
        return localizedCombo(fallbackAction[keyName] || "")
    }
    FileView {
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.process(text())
    }
    function process(text) {
        var res = readShortcuts(text)
        raw = res.items
        byAction = res.byAction
    }
    function keycap(t, withShift) {
        var names = {
            Mod: "Meta", Ctrl: "Ctrl", Alt: "Alt", Shift: "Shift", Return: "Enter", Space: "Space",
            Escape: "Esc", Delete: "Del", Print: "PrtSc", Page_Up: "PgUp", Page_Down: "PgDn",
            Plus: "Plus", Minus: "Minus", Period: ".", Left: "←", Right: "→", Up: "↑", Down: "↓", Home: "Home",
            End: "End", Tab: "Tab", WheelScrollDown: "Wheel ↓", WheelScrollUp: "Wheel ↑"
        }
        if (t === "Apostrophe")
            return withShift ? "?" : "'"
        return names[t] !== undefined ? names[t] : t
    }
    function readShortcuts(text) {
        var items = []
        var lookup = {}
        var re = /^\s*([A-Za-z0-9_+]+)\s[^{]*hotkey-overlay-title="([^"]+)"[^{]*\{([^}]+)\}/
        var reSec = /^\s*\/\/\s*---\s*([^(:]+?)\s*(?:[(:].*)?---\s*$/
        var cat = "Other"
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var ms = reSec.exec(lines[i])
            if (ms) {
                cat = ms[1]
                continue
            }
            var m = re.exec(lines[i])
            if (!m)
                continue
            var parts = m[1].split("+")
            var shift = parts.indexOf("Shift") >= 0 && parts[parts.length - 1] === "Apostrophe"
            var pretty = []
            for (var j = 0; j < parts.length; j++) {
                if (shift && parts[j] === "Shift")
                    continue
                pretty.push(keycap(parts[j], shift))
            }
            var combo = pretty.join("+")
            var bodyText = m[3].trim()
            var mKeys = /\/\/\s*keywords:\s*(.*?)\s*$/.exec(lines[i])
            items.push({ combo: combo, heading: m[2], category: cat, keywords: mKeys ? mKeys[1] : "" })
            var mSpawn = /spawn\s+"[^"]*\/([^/"\s]+)"/.exec(bodyText)
            var action = mSpawn ? mSpawn[1] : bodyText.replace(/;.*$/, "").trim().split(/\s+/)[0]
            if (action && /hotkey-overlay-title="Terminal"/.test(lines[i]))
                action = "terminal"
            if (action && /hotkey-overlay-title="Files"/.test(lines[i]))
                action = "files"
            if (action && !lookup[action])
                lookup[action] = combo
        }
        return { items: items, byAction: lookup }
    }
}
