// SPDX-License-Identifier: GPL-3.0-or-later
// Calendar notes and their reminders.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property var notes: []
    property bool loaded: false
    readonly property int maxNotes: 500
    readonly property int maxText: 140

    readonly property real tolerance: 12 * 3600 * 1000
    readonly property string filePath: Theme.dirName + "/agenda.json"

    readonly property var summaryText: {
        var r = ({})
        for (var i = 0; i < notes.length; i++) {
            var n = notes[i]
            if (!r[n.date])
                r[n.date] = { total: 0, pending: 0 }
            r[n.date].total++
            if (!n.isDone)
                r[n.date].pending++
        }
        return r
    }

    property real nextNotice: 0
    property var _queue: []

    function begin() {
        if (!_reading) {
            _reading = true
            fileName.reload()
        }
    }
    property bool _reading: false

    function _validate(n) {
        return n && typeof n.id === "string" && n.id !== ""
            && typeof n.date === "string" && /^\d{4}-\d{2}-\d{2}$/.test(n.date)
            && typeof n.text === "string" && n.text.trim() !== ""
            && (n.hour === "" || (typeof n.hour === "string" && /^([01]\d|2[0-3]):[0-5]\d$/.test(n.hour)))
    }
    function ofDay(keyName) {
        var l = []
        for (var i = 0; i < notes.length; i++)
            if (notes[i].date === keyName)
                l.push(notes[i])

        l.sort(function (a, b) {
            if (a.hour !== b.hour) {
                if (a.hour === "") return 1
                if (b.hour === "") return -1
                return a.hour < b.hour ? -1 : 1
            }

            return notes.indexOf(a) - notes.indexOf(b)
        })
        return l
    }
    function _instant(n) {
        var p = n.date.split("-")
        var h = n.hour.split(":")
        return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]), Number(h[0]), Number(h[1]), 0, 0).getTime()
    }

    function interpret(entry) {
        var t = String(entry).trim()
        var m = /^([01]?\d|2[0-3])[:.]([0-5]\d)\s+(.+)$/.exec(t)
        if (m)
            return { hour: (m[1].length < 2 ? "0" : "") + m[1] + ":" + m[2], text: m[3].trim().substring(0, maxText) }
        return { hour: "", text: t.substring(0, maxText) }
    }

    function add(keyName, entry) {
        var d = interpret(entry)
        if (d.text === "" || notes.length >= maxNotes || !/^\d{4}-\d{2}-\d{2}$/.test(keyName))
            return false
        var n = { id: Date.now().toString(36) + Math.floor(Math.random() * 46656).toString(36),
            date: keyName, text: d.text, hour: d.hour, isDone: false, notified: false }

        if (n.hour !== "" && _instant(n) <= Date.now())
            n.notified = true
        notes = notes.concat([n])
        _save()
        reschedule()
        return true
    }
    function toggleDone(id) {
        _change(id, function (n) {
            n.isDone = !n.isDone
        })
    }
    function remove(id) {
        var l = []
        for (var i = 0; i < notes.length; i++)
            if (notes[i].id !== id)
                l.push(notes[i])
        notes = l
        _save()
        reschedule()
    }
    function _change(id, f) {
        var l = []
        for (var i = 0; i < notes.length; i++) {
            var n = Object.assign({}, notes[i])
            if (n.id === id)
                f(n)
            l.push(n)
        }
        notes = l
        _save()
        reschedule()
    }

    FileView {
        id: fileName
        path: root.filePath
        atomicWrites: true
        printErrors: false
        onLoaded: {
            var l = []
            try {
                var d = JSON.parse(text())
                var origin = Array.isArray(d) ? d : (d && Array.isArray(d.notes) ? d.notes : [])
                for (var i = 0; i < origin.length && l.length < root.maxNotes; i++) {
                    var n = origin[i]
                    if (root._validate(n))
                        l.push({ id: n.id, date: n.date, text: n.text.substring(0, root.maxText), hour: n.hour,
                            isDone: n.isDone === true, notified: n.notified === true })
                }
            } catch (e) {
                l = []
                root._backingUp = true
            }
            root.notes = l
            root._ready()
        }
        onLoadFailed: {
            root._backingUp = true
            root.notes = []
            root._ready()
        }
    }
    function _ready() {
        loaded = true
        reschedule()
    }
    property string _pendingText: ""
    property bool _backingUp: false
    function _save() {
        _pendingText = JSON.stringify({ version: 1, notes: notes }, null, 1) + "\n"

        if (!createFolder.running && !fallback.running)
            createFolder.running = true
    }
    Process {
        id: createFolder
        command: [Paths.mkdir, "-p", Theme.dirName]
        onExited: {
            if (root._backingUp) {
                root._backingUp = false
                fallback.running = true
            } else {
                fileName.setText(root._pendingText)
            }
        }
    }
    Process {
        id: fallback
        command: [Paths.backupCorrupt, root.filePath]
        onExited: fileName.setText(root._pendingText)
    }

    function _next() {
        var better = null, t = 0
        for (var i = 0; i < notes.length; i++) {
            var n = notes[i]
            if (n.hour === "" || n.isDone || n.notified)
                continue
            var ti = _instant(n)
            if (better === null || ti < t) {
                better = n
                t = ti
            }
        }
        return better === null ? 0 : t
    }

    function reschedule() {
        if (!loaded)
            return
        noticeMsg.stop()
        nextNotice = 0
        var nowTime = Date.now()
        var swap = false
        var l = notes.map(function (n) {
            if (n.hour !== "" && !n.isDone && !n.notified && nowTime - _instant(n) > tolerance) {
                swap = true
                return Object.assign({}, n, { notified: true })
            }
            return n
        })
        if (swap) {
            notes = l
            _save()
        }
        var t = _next()
        if (t === 0)
            return
        nextNotice = t

        noticeMsg.interval = Math.max(50, Math.min(2147483000, t - nowTime))
        noticeMsg.start()
    }
    function toResumption() {
        reschedule()
    }
    Timer {
        id: noticeMsg
        repeat: false
        onTriggered: root._fire()
    }
    function _fire() {
        var nowTime = Date.now()
        var due = []
        var l = notes.map(function (n) {
            if (n.hour !== "" && !n.isDone && !n.notified && _instant(n) <= nowTime + 1000) {
                due.push(n)
                return Object.assign({}, n, { notified: true })
            }
            return n
        })
        if (due.length > 0) {
            notes = l
            _save()
            _queue = _queue.concat(due)
            _sendNext()
        }
        reschedule()
    }
    function _sendNext() {
        if (alert.running || _queue.length === 0)
            return
        var n = _queue[0]
        _queue = _queue.slice(1)
        alert.command = [Paths.notifySend, "-a", I18n.t("agenda.title"), "-u", "normal", "-i", "appointment-soon",
            "--", I18n.t("agenda.reminder", { hour: n.hour }), n.text]
        alert.running = true
    }
    Process {
        id: alert
        onExited: root._sendNext()
    }
}
