// SPDX-License-Identifier: GPL-3.0-or-later
// Windows, workspaces and outputs, kept up to date from the niri event stream.
// Nothing polls: if the stream ends it is opened again with a growing delay.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property bool hasNiri: {
        var s = Quickshell.env("NIRI_SOCKET")
        return s ? String(s) !== "" : false
    }

    property bool available: false
    property bool overviewOpen: false
    property var active: ({})
    property var counts: ({})
    property string outputFocused: ""

    property bool hasFocusedWindow: false
    property string focusedApp: ""
    property string titleFocused: ""
    property int focusedId: -1
    property bool floatingFocused: false

    property var columnsPerOutput: ({})
    property int focusedRatio: 0
    property string focusedWindowOutput: ""
    property bool fullscreenFocused: false
    readonly property var widthSteps: [33, 50, 67, 100]
    readonly property int niriGap: 12
    property var _outputWidth: ({})
    property var _lay: ({})
    property string _outputsKey: ""
    property bool _outputsPending: false

    function reloadOutputs() {
        if (!hasNiri)
            return
        if (outputList.running) {
            _outputsPending = true
            return
        }
        outputList.running = true
    }

    property int previousId: -1
    property int desktopId: -1
    readonly property bool onDesktop: desktopId >= 0 && previousId >= 0
        && active[outputFocused] === desktopId && (counts[desktopId] || 0) === 0

    property var _idx: ({})
    property var _workspaceName: ({})
    property int minimizedWorkspace: -1
    property int windowsRevision: 0
    // Titles change several times a second in some terminals, so they do not
    // count as a change of the window list.
    property int titlesRevision: 0
    property var _info: ({})
    property var _focus: null

    readonly property bool hasFocus: _focus !== null && _focus !== undefined
    property var _last: null
    property var _outputOf: ({})
    property var _windows: ({})
    property int _wait: 1000
    property bool _closing: false

    property var casts: []

    signal isMinimized(string app, string outputName)

    function activeWorkspaceColumns(outputName) {
        return columnsPerOutput[outputName] || []
    }

    function _nearestStep(pct) {
        var better = 0
        for (var i = 1; i < widthSteps.length; i++) {
            if (Math.abs(widthSteps[i] - pct) < Math.abs(widthSteps[better] - pct))
                better = i
        }
        return better
    }

    function _ratio(widthPx, outputName) {
        var d = _outputWidth[outputName]
        var W = d ? d.w : 1920
        var p = Math.round((widthPx + niriGap) / Math.max(1, W - niriGap) * 100)
        var e = widthSteps[_nearestStep(p)]
        return Math.abs(e - p) <= 2 ? e : Math.max(1, Math.min(100, p))
    }

    function _sameColumns(a, b) {
        var n = 0
        for (var outputName in a) {
            n++
            var x = a[outputName], y = b[outputName]
            if (y === undefined || x.length !== y.length)
                return false
            for (var i = 0; i < x.length; i++) {
                var p = x[i], q = y[i]
                if (p.id !== q.id || p.windowId !== q.windowId || p.widthPx !== q.widthPx
                        || p.ratio !== q.ratio || p.isFocused !== q.isFocused || p.counter !== q.counter)
                    return false
            }
        }
        for (var k in b)
            n--
        return n === 0
    }
    function _sameTally(a, b) {
        var n = 0
        for (var ws in a) {
            n++
            if (a[ws] !== b[ws])
                return false
        }
        for (var k in b)
            n--
        return n === 0
    }

    function _recalcColumns() {
        var res = {}
        var ws = {}
        for (var s in active)
            ws[active[s]] = s
        var byWorkspace = {}
        for (var idText in _lay) {
            var l = _lay[idText]
            var w = _windows[idText]
            if (!l || l.floats || w === undefined || ws[w] === undefined)
                continue
            if (!byWorkspace[w])
                byWorkspace[w] = {}
            var c = byWorkspace[w][l.col]
            if (!c) {
                c = { id: l.col, windowId: Number(idText), row: l.row, widthPx: l.w, counter: 0, isFocused: false }
                byWorkspace[w][l.col] = c
            }
            c.counter++
            if (l.row < c.row) {
                c.row = l.row
                c.windowId = Number(idText)
            }
            if (Number(idText) === focusedId)
                c.isFocused = true
        }
        for (var wid in byWorkspace) {
            var outputName = ws[wid]
            var items = []
            for (var k in byWorkspace[wid]) {
                var col = byWorkspace[wid][k]
                items.push({ id: col.id, windowId: col.windowId, widthPx: Math.round(col.widthPx),
                    ratio: _ratio(col.widthPx, outputName), isFocused: col.isFocused, floating: false, counter: col.counter })
            }
            items.sort(function (a, b) { return a.id - b.id })
            res[outputName] = items
        }
        if (!_sameColumns(res, columnsPerOutput))
            columnsPerOutput = res

        var sv = focusedId >= 0 ? (_outputOf[_windows[focusedId]] || outputFocused) : ""
        if (focusedWindowOutput !== sv)
            focusedWindowOutput = sv
        var pr = 0, pc = false
        var le = focusedId >= 0 ? _lay[focusedId] : undefined
        if (le) {
            var exit = _outputOf[_windows[focusedId]] || outputFocused
            var dd = _outputWidth[exit]
            pr = le.floats ? Math.max(1, Math.min(100, Math.round(le.w / (dd ? dd.w : 1920) * 100))) : _ratio(le.w, exit)
            pc = !!dd && le.w >= dd.w && le.h >= dd.h
        }
        if (focusedRatio !== pr)
            focusedRatio = pr
        if (fullscreenFocused !== pc)
            fullscreenFocused = pc
    }

    function windowsOn(outputName) {
        var ws = active[outputName]
        if (ws === undefined)
            return -1
        return counts[ws] || 0
    }

    function _lastOf(outputName) {
        var better = -1, betterIdx = -1
        for (var id in _outputOf) {
            var numericId = Number(id)
            if (numericId === minimizedWorkspace)
                continue
            if (_outputOf[id] === outputName && _idx[id] > betterIdx) {
                betterIdx = _idx[id]
                better = numericId
            }
        }
        return better
    }

    function appState(appIds) {
        var res = { total: 0, shown: 0, minimized: 0, isFocused: false, items: [] }
        if (!appIds || appIds.length === 0)
            return res
        for (var idText in _info) {
            var info = _info[idText]
            var appLow = String(info.app || "").toLowerCase()
            if (appIds.indexOf(appLow) < 0)
                continue
            var numericId = Number(idText)
            var ws = _windows[idText]

            var min = minimizedWorkspace >= 0 && ws === minimizedWorkspace && active[_outputOf[minimizedWorkspace]] !== minimizedWorkspace
            var focused = _focus !== null && _focus !== undefined && Number(_focus) === numericId
            res.total++
            if (min)
                res.minimized++
            else
                res.shown++
            if (focused)
                res.isFocused = true
            res.items.push({ id: numericId, title: info.title || info.app, ws: ws, isMinimized: min, isFocused: focused,
                desktop: min ? 0 : desktopNumber(ws), outputName: ws !== undefined ? (_outputOf[ws] || "") : "" })
        }
        res.items.sort(function (a, b) { return a.id - b.id })
        return res
    }

    function appsOpen() {
        var res = []
        var ids = Object.keys(_info).map(Number).sort(function (a, b) { return a - b })
        for (var i = 0; i < ids.length; i++) {
            var app = String(_info[ids[i]].app || "")
            if (res.indexOf(app) < 0)
                res.push(app)
        }
        return res
    }

    function desktopsOf(outputName) {
        var ids = []
        for (var id in _outputOf) {
            var n = Number(id)
            if (n !== minimizedWorkspace && _outputOf[id] === outputName)
                ids.push(n)
        }
        ids.sort(function (a, b) { return _idx[a] - _idx[b] })
        if (ids.length > 0 && (counts[ids[ids.length - 1]] || 0) === 0 && active[outputName] !== ids[ids.length - 1])
            ids.pop()
        var res = []
        for (var i = 0; i < ids.length; i++)
            res.push({ id: ids[i], idx: _idx[ids[i]], num: i + 1 })
        return res
    }

    function desktopNumber(ws) {
        if (ws === undefined || ws === null || ws === minimizedWorkspace)
            return 0
        var l = desktopsOf(_outputOf[ws])
        for (var i = 0; i < l.length; i++) {
            if (l[i].id === ws)
                return l[i].num
        }
        return 0
    }

    function newDesktopOn(outputName, windowWorkspace) {
        var u = _lastOf(outputName)
        if (u < 0 || u === windowWorkspace || (counts[u] || 0) > 0)
            return -1
        return u
    }

    function moveWindowToWorkspace(windowId, targetWorkspace) {
        if (!hasNiri || windowId === undefined || windowId < 0 || _idx[targetWorkspace] === undefined)
            return
        var steps = []
        var originWorkspace = _windows[String(windowId)]
        var so = originWorkspace !== undefined ? _outputOf[originWorkspace] : ""
        var sd = _outputOf[targetWorkspace] || ""
        if (so !== "" && sd !== "" && so !== sd)
            steps.push([Paths.niri, "msg", "action", "move-window-to-monitor", "--id", String(windowId), sd])
        steps.push([Paths.niri, "msg", "action", "move-window-to-workspace",
            "--window-id", String(windowId), "--focus", "false", String(_idx[targetWorkspace])])
        _runQueue(steps)
    }

    function minimizeWindow(id) {
        if (!hasNiri || id === undefined || id < 0)
            return
        Quickshell.execDetached([Paths.minimize, String(id)])
    }

    function _act(args) {
        if (!hasNiri)
            return
        Quickshell.execDetached([Paths.niri, "msg", "action"].concat(args))
    }
    function focusWindow(id) {
        if (id === undefined || id < 0)
            return
        _act(["focus-window", "--id", String(id)])
    }

    property int _queuedFocus: -1
    function focusInOrder(id) {
        if (!hasNiri || id === undefined || id < 0)
            return
        _queuedFocus = id
        _launchFocus()
    }
    function _launchFocus() {
        if (focusSorted.running || _queuedFocus < 0)
            return
        focusSorted.command = [Paths.niri, "msg", "action", "focus-window", "--id", String(_queuedFocus)]
        _queuedFocus = -1
        focusSorted.running = true
    }
    Process {
        id: focusSorted
        onRunningChanged: {
            if (!running)
                Qt.callLater(root._launchFocus)
        }
    }

    function toggleWidthColumn() {
        _act(["set-column-width", focusedRatio >= 85 ? "50%" : "100%"])
    }

    function cycleWidthColumn(steps) {
        if (!steps)
            return
        var i = Math.max(0, Math.min(widthSteps.length - 1, _nearestStep(focusedRatio) + steps))
        if (widthSteps[i] === focusedRatio)
            return
        _act(["set-column-width", widthSteps[i] + "%"])
    }

    function minimizeCurrentWindow() {
        if (!hasNiri)
            return
        Quickshell.execDetached(focusedId > 0 ? [Paths.minimize, String(focusedId)] : [Paths.minimize])
    }
    function closeCurrentWindow() {
        _act(focusedId > 0 ? ["close-window", "--id", String(focusedId)] : ["close-window"])
    }

    function stopCast(sessionId) {
        if (sessionId === undefined || sessionId < 0)
            return
        _act(["stop-cast", "--session-id", String(sessionId)])
    }

    function infoWindow(id) {
        var _v = windowsRevision + titlesRevision
        return _info[id] || null
    }

    function ownWindowId(title) {
        for (var k in _info)
            if (_info[k].app === "org.quickshell" && _info[k].title === title)
                return Number(k)
        return -1
    }

    function restoreWindow(id) {
        if (id === undefined || id < 0)
            return
        restoreWindows([id])
    }

    function restoreWindows(ids) {
        if (!hasNiri || !ids || ids.length === 0)
            return
        var valid = []
        for (var i = 0; i < ids.length; i++) {
            if (ids[i] !== undefined && ids[i] >= 0)
                valid.push(ids[i])
        }
        if (valid.length === 0)
            return
        var focusTarget = valid[valid.length - 1]
        var outputTarget = outputFocused
        var currentWorkspace = active[outputTarget]
        var targetIndex = currentWorkspace !== undefined ? _idx[currentWorkspace] : undefined
        if (targetIndex === undefined || currentWorkspace === minimizedWorkspace) {
            Quickshell.execDetached([Paths.niri, "msg", "action", "focus-window", "--id", String(focusTarget)])
            return
        }
        var steps = []
        for (var j = 0; j < valid.length; j++) {
            var wid = valid[j]
            var originWorkspace = _windows[String(wid)]
            var outputOrigin = originWorkspace !== undefined ? _outputOf[originWorkspace] : ""
            if (outputTarget !== "" && outputOrigin !== "" && outputOrigin !== outputTarget) {
                steps.push([Paths.niri, "msg", "action", "move-window-to-monitor", "--id", String(wid), outputTarget])
            }
            steps.push([Paths.niri, "msg", "action", "move-window-to-workspace",
                "--window-id", String(wid), "--focus", "false", String(targetIndex)])
        }
        steps.push([Paths.niri, "msg", "action", "focus-window", "--id", String(focusTarget)])
        _runQueue(steps)
    }

    function _runQueue(steps) {
        if (!steps || steps.length === 0)
            return
        var p = queueStep.createObject(root, {
            command: steps[0],
            pending: steps.slice(1)
        })
        p.running = true
    }

    function launchOrFocusApp(app) {
        if (!app)
            return false
        var st = available ? appState(app.appIds) : { total: 0, items: [] }
        if (st.total === 0) {
            Launcher.open(app.order, "", app.label)
            return false
        }
        var shown = []
        for (var i = 0; i < st.items.length; i++) {
            if (!st.items[i].isMinimized)
                shown.push(st.items[i])
        }
        if (shown.length === 0) {
            restoreWindow(st.items[0].id)
            return true
        }
        var focusIdx = -1
        for (var j = 0; j < shown.length; j++) {
            if (shown[j].isFocused) {
                focusIdx = j
                break
            }
        }
        var goal = null
        if (focusIdx >= 0) {
            if (shown.length === 1) {
                if (st.total === 1)
                    minimizeWindow(shown[0].id)
                return true
            }
            goal = shown[(focusIdx + 1) % shown.length]
        } else {
            goal = shown[0]
        }
        Quickshell.execDetached([Paths.niri, "msg", "action", "focus-window", "--id", String(goal.id)])
        return true
    }

    function cycleApp(appIds, step) {
        var l = available ? appState(appIds).items.filter(function (v) { return !v.isMinimized }) : []
        if (l.length === 0)
            return
        var i = -1
        for (var j = 0; j < l.length; j++)
            if (l[j].isFocused)
                i = j
        var o = l[i < 0 ? (step > 0 ? 0 : l.length - 1) : (i + step + l.length) % l.length]
        Quickshell.execDetached([Paths.niri, "msg", "action", "focus-window", "--id", String(o.id)])
    }

    Component {
        id: queueStep
        Process {
            property var pending: []
            onExited: {
                if (pending && pending.length > 0)
                    root._runQueue(pending)
                destroy()
            }
        }
    }

    function toggleDesktop() {
        if (!hasNiri || !available)
            return
        var outputName = outputFocused
        var current = active[outputName]
        if (current === undefined)
            return
        if (onDesktop) {
            if (_idx[previousId] !== undefined && _outputOf[previousId] === outputName) {
                var targetValue = previousId
                desktopId = -1
                previousId = -1
                Quickshell.execDetached([Paths.niri, "msg", "action", "focus-workspace", String(_idx[targetValue])])
                return
            }
            previousId = -1
            desktopId = -1
            return
        }
        var last = _lastOf(outputName)
        if (last < 0 || last === current)
            return
        previousId = (counts[current] || 0) > 0 ? current : -1
        if (previousId < 0) {

            desktopId = -1
        } else {
            desktopId = last
        }
        Quickshell.execDetached([Paths.niri, "msg", "action", "focus-workspace", String(_idx[last])])
    }

    function _recount() {
        var c = {}
        for (var id in _windows) {
            var ws = _windows[id]
            if (ws !== null && ws !== undefined)
                c[ws] = (c[ws] || 0) + 1
        }

        if (!_sameTally(c, counts))
            counts = c

        if (minimizedWorkspace >= 0 && (c[minimizedWorkspace] || 0) === 0)
            minimizedCleaner.restart()
        else
            minimizedCleaner.stop()
    }
    Timer {
        id: minimizedCleaner
        interval: 1500
        onTriggered: {
            if (root.hasNiri && root.minimizedWorkspace >= 0 && (root.counts[root.minimizedWorkspace] || 0) === 0)
                Quickshell.execDetached([Paths.niri, "msg", "action", "unset-workspace-name", "minimized"])
        }
    }

    function _publishFocus() {
        var id = _focus
        if (id !== null && id !== undefined) {
            _last = id
        } else if (_last !== null && windowsOn(outputFocused) > 0) {
            id = _last
        }
        var i = id !== null && id !== undefined ? _info[id] : undefined
        var found = i !== undefined
        var app = found ? i.app : ""
        var title = found ? i.title : ""
        var ident = found ? Number(id) : -1
        var floats = found ? i.floats === true : false
        if (focusedId !== ident)
            focusedId = ident
        if (floatingFocused !== floats)
            floatingFocused = floats
        if (hasFocusedWindow !== found)
            hasFocusedWindow = found
        if (focusedApp !== app)
            focusedApp = app
        if (titleFocused !== title)
            titleFocused = title
    }
    function _saveLayout(id, lay, floats) {
        var p = lay && lay.pos_in_scrolling_layout
        var t = lay && lay.tile_size
        if (!t) {
            delete _lay[id]
            return
        }
        _lay[id] = { col: p ? p[0] : -1, row: p ? p[1] : -1, w: t[0], h: t[1], floats: floats === true || !p }
    }
    function _saveWindow(w) {
        _saveLayout(w.id, w.layout, w.is_floating)
        _info[w.id] = { app: w.app_id || "", title: w.title || "", floats: w.is_floating === true }
        if (w.is_focused)
            _focus = w.id
    }

    function _onlyTitleChanged(w) {
        var known = _info[w.id], lay = _lay[w.id], next = w.layout || {}
        if (!known || !lay || _windows[w.id] !== w.workspace_id || known.app !== (w.app_id || "")
            || known.floats !== (w.is_floating === true) || known.title === (w.title || "")
            || (w.is_focused === true) !== (_focus === w.id))
            return false
        var pos = next.pos_in_scrolling_layout, size = next.tile_size
        return size && lay.w === size[0] && lay.h === size[1]
            && lay.col === (pos ? pos[0] : -1) && lay.row === (pos ? pos[1] : -1)
    }

    function _event(line) {
        var ev
        try {
            ev = JSON.parse(line)
        } catch (e) {
            return
        }

        if (ev.CastsChanged) {
            casts = ev.CastsChanged.casts || []
            return
        } else if (ev.CastStartedOrChanged) {
            var updated = ev.CastStartedOrChanged.cast
            var remainder = casts.filter(function (c) { return c.stream_id !== updated.stream_id })
            remainder.push(updated)
            casts = remainder
            return
        } else if (ev.CastStopped) {
            var stopped = ev.CastStopped.stream_id
            casts = casts.filter(function (c) { return c.stream_id !== stopped })
            return
        }
        if (ev.WorkspacesChanged) {
            var a = {}, s = {}, ix = {}, name = {}
            var minId = -1
            var items = ev.WorkspacesChanged.workspaces
            for (var i = 0; i < items.length; i++) {
                s[items[i].id] = items[i].output
                ix[items[i].id] = items[i].idx
                name[items[i].id] = items[i].name || ""
                if (items[i].name === "minimized")
                    minId = items[i].id
                if (items[i].is_active)
                    a[items[i].output] = items[i].id
                if (items[i].is_focused && items[i].output)
                    outputFocused = items[i].output
            }
            var outputNames = []
            for (var wk in s) {
                if (s[wk] && outputNames.indexOf(s[wk]) < 0)
                    outputNames.push(s[wk])
            }
            var keyName = outputNames.sort().join("|")
            if (keyName !== _outputsKey) {
                _outputsKey = keyName
                reloadOutputs()
            }
            _outputOf = s
            _idx = ix
            _workspaceName = name
            minimizedWorkspace = minId
            if (previousId >= 0 && ix[previousId] === undefined) {
                previousId = -1
                desktopId = -1
            }
            active = a
            _recount()
            _publishFocus()
            windowsRevision++
            available = true
            _wait = 1000
        } else if (ev.WorkspaceActivated) {
            var wid = ev.WorkspaceActivated.id

            if (wid !== desktopId && wid !== previousId) {
                previousId = -1
                desktopId = -1
            }
            var outputName = _outputOf[wid]
            if (outputName !== undefined && ev.WorkspaceActivated.focused && outputFocused !== outputName)
                outputFocused = outputName
            if (outputName !== undefined && active[outputName] !== wid) {
                var n = Object.assign({}, active)
                n[outputName] = wid
                active = n
            }
            _publishFocus()
        } else if (ev.WindowsChanged) {
            var v = {}
            var ws = ev.WindowsChanged.windows
            for (var j = 0; j < ws.length; j++)
                v[ws[j].id] = ws[j].workspace_id
            _windows = v
            _recount()
            _info = {}
            _lay = {}
            _focus = null
            _last = null
            for (var k = 0; k < ws.length; k++)
                _saveWindow(ws[k])
            _publishFocus()
            windowsRevision++
        } else if (ev.WindowOpenedOrChanged) {
            var w = ev.WindowOpenedOrChanged.window
            var before = _windows[w.id]
            if (_onlyTitleChanged(w)) {
                _info[w.id].title = w.title || ""
                titlesRevision++
                if (w.is_focused)
                    _publishFocus()
                return
            }
            if (before !== w.workspace_id) {
                _windows[w.id] = w.workspace_id
                _recount()
            }
            _saveWindow(w)
            _publishFocus()
            windowsRevision++
            if (before !== undefined && before !== w.workspace_id && minimizedWorkspace >= 0 && w.workspace_id === minimizedWorkspace)
                isMinimized(w.app_id || "", _outputOf[minimizedWorkspace] || "")
        } else if (ev.WindowFocusChanged) {
            _focus = ev.WindowFocusChanged.id
            _publishFocus()
            windowsRevision++
        } else if (ev.WindowClosed) {
            var closedId = ev.WindowClosed.id
            if (closedId in _windows) {
                delete _windows[closedId]
                _recount()
            }
            delete _info[closedId]
            delete _lay[closedId]
            if (_focus === closedId)
                _focus = null
            if (_last === closedId)
                _last = null
            _publishFocus()
            windowsRevision++
        } else if (ev.WindowLayoutsChanged) {
            var ch = ev.WindowLayoutsChanged.changes
            for (var q = 0; q < ch.length; q++) {
                var inf = _info[ch[q][0]]
                _saveLayout(ch[q][0], ch[q][1], inf ? inf.floats : false)
            }
        } else if (ev.ConfigLoaded) {
            reloadOutputs()
        } else if (ev.OverviewOpenedOrClosed) {
            overviewOpen = ev.OverviewOpenedOrClosed.is_open
        }
        if (!ev.OverviewOpenedOrClosed)
            _recalcColumns()
    }

    Process {
        id: flow
        command: [Paths.niri, "msg", "--json", "event-stream"]
        running: root.hasNiri
        stdout: SplitParser {
            onRead: payload => root._event(payload)
        }
        onRunningChanged: {
            if (running || !root.hasNiri || root._closing)
                return

            root.available = false
            root.casts = []
            root.overviewOpen = false
            root.previousId = -1
            root.desktopId = -1
            root._info = {}
            root._lay = {}
            root._focus = null
            root._last = null
            root._publishFocus()
            root._recalcColumns()
            retry.interval = root._wait
            root._wait = Math.min(30000, root._wait * 2)
            retry.restart()
        }
    }

    Process {
        id: outputList
        command: [Paths.niri, "msg", "--json", "outputs"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    var o = JSON.parse(text)
                    var m = {}
                    for (var n in o) {
                        if (o[n] && o[n].logical)
                            m[n] = { w: o[n].logical.width, h: o[n].logical.height }
                    }
                    root._outputWidth = m
                    root._recalcColumns()
                } catch (e) {
                }
            }
        }
        onExited: {
            if (root._outputsPending) {
                root._outputsPending = false
                Qt.callLater(root.reloadOutputs)
            }
        }
    }

    Timer {
        id: retry
        repeat: false
        onTriggered: flow.running = true
    }

    Component.onDestruction: {
        _closing = true
        retry.stop()
        minimizedCleaner.stop()
        flow.running = false
        outputList.running = false
    }
}
