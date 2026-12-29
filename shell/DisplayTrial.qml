// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
import Quickshell

// A resolution, scale or orientation change is applied live and only written to
// disk once confirmed. It lives outside the settings window so that closing the
// window cannot strand an unreadable screen.
Singleton {
    id: root

    readonly property int window: 15
    // What is applied and not yet saved: one entry per output setting, each
    // with the value to go back to.
    property var pending: null
    property var _asking: []
    property int remaining: 0

    function _find(list, name, key) {
        return (list || []).find(c => c.name === name && c.key === key)
    }
    // A refused change leaves whatever is already on trial, and its countdown, untouched.
    function start(name, key, value, previous) {
        var older = _find(_asking, name, key) || _find(pending, name, key)
        var change = { name: name, key: key, value: String(value), previous: String(older ? older.previous : previous) }
        _asking = _asking.concat([change])
        Backend.run(["outputs", "try", name, key, change.value])
    }
    function keep() {
        if (!pending)
            return
        pending.forEach(c => Backend.run(["outputs", "keep", c.name, c.key, c.value]))
        pending = null
    }
    function revert() {
        // Changes still waiting for an answer are undone too: the queue keeps the order.
        var all = (pending || []).concat(_asking.filter(c => !_find(pending, c.name, c.key)))
        _asking = []
        pending = null
        all.forEach(c => Backend.run(["outputs", "try", c.name, c.key, c.previous]))
    }

    Connections {
        target: Backend
        function onDone(group, ok, args) {
            if (args[1] !== "try")
                return
            var asked = root._asking.find(c => c.name === args[2] && c.key === args[3] && c.value === args[4])
            if (!asked)
                return
            root._asking = root._asking.filter(c => c !== asked)
            if (!ok)
                return
            root.remaining = root.window
            root.pending = (root.pending || []).filter(c => c.name !== asked.name || c.key !== asked.key).concat([asked])
        }
    }
    Timer {
        running: root.pending !== null
        interval: 1000
        repeat: true
        onTriggered: {
            root.remaining -= 1
            if (root.remaining <= 0)
                root.revert()
        }
    }
}
