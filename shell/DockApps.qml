// SPDX-License-Identifier: GPL-3.0-or-later
// What the dock shows: pinned applications first, then the open ones.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property var fromStock: [DefaultApps.browser.id, DefaultApps.terminal.id, DefaultApps.files.id, DefaultApps.editor.id]
    // A new default takes the dock slot of the one it replaces.
    property var _previousStock: []
    onFromStockChanged: {
        var before = _previousStock
        _previousStock = fromStock.slice()
        if (before.length === 0)
            return
        var next = pinned.map(id => {
            var i = before.indexOf(id)
            return i >= 0 ? fromStock[i] : id
        }).filter((id, i, all) => id !== "" && all.indexOf(id) === i)
        if (next.join("\n") !== pinned.join("\n"))
            _save(next)
    }

    readonly property var own: {
        var m = Object.create(null)
        var l = ShellState.mainApps
        for (var i = 0; i < l.length; i++)
            m[l[i].id] = l[i]
        return m
    }
    onOwnChanged: {
        _keys = Object.create(null)
        recompute()
    }

    // A role without an application has an empty id and gets no slot.
    property var pinned: _stock()
    function _stock() {
        return fromStock.filter((id, i, all) => id !== "" && all.indexOf(id) === i)
    }

    property var payload: ({ items: [], lookup: Object.create(null) })
    property string _signature: ""
    property var _keys: Object.create(null)
    readonly property int nEntries: DesktopEntries.applications.values.length

    Connections {
        target: AppNames
        function onRevisionChanged() {
            root._keys = Object.create(null)
            root.recompute()
        }
        function onNamesChanged() { root.recompute() }
    }
    onPinnedChanged: recompute()
    Connections {
        target: NiriState
        function onWindowsRevisionChanged() { root.recompute() }
        function onAvailableChanged() { root.recompute() }
    }

    readonly property string dirName: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/lucent"
    FileView {
        id: fileName
        path: root.dirName + "/dock.json"
        blockLoading: true
        atomicWrites: true
        printErrors: false
    }
    function _load(text) {
        try {
            var d = JSON.parse(text)
            if (d && Array.isArray(d.pinned)) {
                var f = []
                for (var i = 0; i < d.pinned.length; i++) {
                    var c = d.pinned[i]
                    if (typeof c === "string" && c !== "" && f.indexOf(c) < 0)
                        f.push(c)
                }

                if (f.length > 0 || d.pinned.length === 0)
                    return f
            }
        } catch (e) {
        }
        return _stock()
    }
    function _save(f) {
        pinned = f
        fileName.setText(JSON.stringify({ version: 1, pinned: f }, null, 2) + "\n")
    }
    Component.onCompleted: {
        Quickshell.execDetached([Paths.mkdir, "-p", dirName])
        _previousStock = fromStock.slice()
        pinned = _load(fileName.text())
        recompute()
    }

    function _entryOf(appId) {
        var lowered = String(appId).toLowerCase()

        var e = DesktopEntries.byId(lowered === "desktopeditors" ? "onlyoffice-desktopeditors" : appId)
        if (e)
            return e
        var l = DesktopEntries.applications.values
        for (var i = 0; i < l.length; i++)
            if (String(l[i].startupClass || "").toLowerCase() === lowered)
                return l[i]
        for (var j = 0; j < l.length; j++)
            if (String(l[j].id).toLowerCase() === lowered)
                return l[j]
        e = DesktopEntries.heuristicLookup(appId)
        if (e)
            return e
        for (var k = 0; k < l.length; k++)
            if (String(l[k].id).toLowerCase().split(".").pop() === lowered)
                return l[k]
        return null
    }
    function keyOf(appId) {
        var c = _keys[appId]
        if (c !== undefined)
            return c
        var lowered = String(appId).toLowerCase()
        for (var k in own)
            if (own[k].appIds.indexOf(lowered) >= 0)
                c = k
        if (c === undefined) {
            var e = appId !== "" ? _entryOf(appId) : null
            c = e ? String(e.id) : "win:" + appId
        }
        _keys[appId] = c
        return c
    }
    function _icon(label) {
        var i = String(label || "")
        if (i === "")
            return ""
        return i.indexOf("/") === 0 ? "file://" + i : Quickshell.iconPath(i, true)
    }
    function _readable(id) {
        var t = String(id).split(".").pop().replace(/[-_]+/g, " ").trim()
        return t === "" ? I18n.t("app.application") : t.charAt(0).toUpperCase() + t.slice(1)
    }

    function _define(keyName) {

        if (keyName === "win:org.quickshell" || keyName === "org.quickshell")
            return { keyName: keyName, label: I18n.t("cc.settings"), iconName: "file://" + Paths.iconSettings,
                     order: [Paths.lucentPanel, "settings"], appIds: ["org.quickshell"], pinnable: false }
        var p = own[keyName]
        if (p)
            return { keyName: keyName, label: p.label, iconName: _icon(p.iconName), order: p.order, appIds: p.appIds.slice(), pinnable: true }
        if (keyName.indexOf("win:") === 0) {
            var id = keyName.slice(8)

            return { keyName: keyName, label: _readable(id), iconName: "", order: [], appIds: [id.toLowerCase()], pinnable: false }
        }
        var e = DesktopEntries.byId(keyName)
        if (!e)
            return null
        var order = [Paths.gtkLaunch, String(e.id)]
        if (e.runInTerminal) {
            order = DefaultApps.terminal.order.concat("-e")
            for (var i = 0; i < e.command.length; i++)
                if (!Launcher.codeField.test(e.command[i]))
                    order.push(e.command[i])
        }
        return { keyName: keyName, label: AppNames.of(e) || _readable(keyName), iconName: _icon(e.icon), order: order, appIds: [], pinnable: true }
    }

    function menuOf(ref, screenName, x, y) {
        var keyName = ""
        for (var k in own)
            if (own[k].label === ref)
                keyName = k
        if (keyName === "") {
            var e = _entryOf(ref)
            if (!e)
                return
            keyName = String(e.id)
        }
        var app = payload.lookup[keyName] || _define(keyName)
        if (!app)
            return
        if (!payload.lookup[keyName])
            app.isPinned = false
        menuByKeyboard = false
        ShellState.openDockMenu(screenName, app, x, y)
    }

    function recompute() {
        var items = [], lookup = Object.create(null)
        for (var i = 0; i < pinned.length; i++) {
            var d = _define(pinned[i])
            if (d) {
                d.isPinned = true
                lookup[d.keyName] = d
                items.push(d)
            }
        }
        if (items.length === 0 && pinned.length > 0 && nEntries > 0) {
            for (var s = 0; s < fromStock.length; s++) {
                var b = _define(fromStock[s])
                if (b) {
                    b.isPinned = true
                    lookup[b.keyName] = b
                    items.push(b)
                }
            }
        }
        var open = NiriState.available ? NiriState.appsOpen() : []
        for (var j = 0; j < open.length; j++) {
            var appId = open[j]
            var keyName = keyOf(appId)
            var app = lookup[keyName]
            if (!app) {
                app = _define(keyName) || _define("win:" + appId)
                app.isPinned = false
                app.appIds = app.appIds.slice()
                lookup[keyName] = app
                items.push(app)
            }
            var lowered = String(appId).toLowerCase()
            if (app.appIds.indexOf(lowered) < 0)
                app.appIds.push(lowered)
        }
        var signature = JSON.stringify(items)
        if (signature !== _signature) {
            _signature = signature
            payload = { items: items, lookup: lookup }
        }
    }

    function _visible(sin) {
        var v = []
        for (var i = 0; i < payload.items.length; i++)
            if (payload.items[i].isPinned && payload.items[i].keyName !== sin)
                v.push(payload.items[i].keyName)
        return v
    }

    function _base() {
        var v = _visible("")
        for (var i = 0; i < v.length; i++)
            if (pinned.indexOf(v[i]) >= 0)
                return pinned.slice()
        return v.length > 0 ? v : pinned.slice()
    }

    function place(keyName, pos) {
        var f = _base().filter(function (c) { return c !== keyName })
        var v = _visible(keyName)
        var slot = f.length
        if (pos !== undefined && pos < v.length)
            slot = f.indexOf(v[Math.max(0, pos)])
        else if (v.length > 0)
            slot = f.indexOf(v[v.length - 1]) + 1
        f.splice(slot, 0, keyName)
        _save(f)
    }
    function canMove(keyName, step) {
        var v = _visible("")
        var i = v.indexOf(keyName)
        return i >= 0 && i + step >= 0 && i + step < v.length
    }
    function move(keyName, step) {
        if (!canMove(keyName, step))
            return false
        place(keyName, _visible("").indexOf(keyName) + step)
        return true
    }

    function remove(keyName) {
        var f = _base()
        var i = f.indexOf(keyName)
        if (i < 0)
            return
        f.splice(i, 1)
        _save(f)
    }

    function neighbor(keyName) {
        for (var i = 0; i < payload.items.length; i++)
            if (payload.items[i].keyName === keyName) {
                var v = payload.items[i + 1] || payload.items[i - 1]
                return v ? v.keyName : ""
            }
        return ""
    }

    property bool menuByKeyboard: false
    property string focusAsked: ""
    function returnToDock(screenName, target) {
        if (!menuByKeyboard)
            return
        focusAsked = target
        Qt.callLater(ShellState.focusDock, screenName)
    }

    readonly property bool hasGlow: !Theme.noShaders && !Theme.reduceTransparency
    property var tones: Object.create(null)
    Variants {
        model: root.payload.items.map(function (a) { return a.keyName })
        ColorQuantizer {
            required property string modelData
            readonly property var app: root.payload.lookup[modelData]
            source: root.hasGlow && app && app.iconName.indexOf("file://") === 0 ? app.iconName : ""
            depth: 4
            rescaleSize: 64
            onColorsChanged: {
                if (colors.length === 0)
                    return
                var t = Object.assign(Object.create(null), root.tones)
                t[modelData] = root.toneOf(colors)
                root.tones = t
            }
        }
    }

    function toneOf(palettes) {
        var n = palettes.length
        if (n === 0)
            return Theme.systemGlow
        var r = 0, g = 0, b = 0, totalWeight = 0, colorCount = 0
        var cr = 0, cg = 0, cb = 0, light = 0
        for (var i = 0; i < n; i++) {
            var c = palettes[i]
            if (c.hsvSaturation > 0.3 && c.hsvValue > 0.35) {
                var p = c.hsvSaturation * c.hsvValue
                r += c.r * p; g += c.g * p; b += c.b * p; totalWeight += p; colorCount++
            }
            if (c.hsvValue > 0.6) {
                cr += c.r; cg += c.g; cb += c.b; light++
            }
        }
        if (colorCount >= 2) {
            var m = Qt.rgba(r / totalWeight, g / totalWeight, b / totalWeight, 1)
            var t0 = Qt.hsva(m.hsvHue, Math.max(0.64, Math.min(0.9, m.hsvSaturation * 1.1)), 1, 1)

            var brightness = 0.2126 * t0.r + 0.7152 * t0.g + 0.0722 * t0.b
            return Qt.hsva(t0.hsvHue, t0.hsvSaturation, Math.min(1, 0.7 / brightness), 1)
        }
        if (light > 0 && (cr - cb) / light > 0.025) {
            var t = Qt.rgba(cr / light, cg / light, cb / light, 1)
            return Qt.hsva(Math.min(t.hsvHue, 0.105), 0.54, 1, 1)
        }
        return light < n * 0.35 ? Theme.glowIce : Theme.systemGlow
    }
}
