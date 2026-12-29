// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Runs lucent-config calls one after another so writes keep their order.
Singleton {
    id: root

    property var _queue: []
    property string lastError: ""
    property string lastErrorGroup: ""
    signal done(string group, bool ok, var args)

    function clearError() {
        lastError = ""
        lastErrorGroup = ""
    }
    function run(args) {
        _queue = _queue.concat([args])
        _next()
    }
    function _next() {
        if (worker.running || _queue.length === 0)
            return
        var args = _queue[0]
        _queue = _queue.slice(1)
        worker.group = args[0]
        worker.args = args
        worker.command = [Paths.lucentConfig].concat(args)
        worker.running = true
    }
    Process {
        id: worker
        property string group: ""
        property var args: []
        stderr: StdioCollector { id: errors; waitForEnd: true }
        onExited: code => {
            var message = String(errors.text).trim().replace(/^lucent-config: /, "")
            root.lastError = code === 0 ? "" : message
            root.lastErrorGroup = group
            if (code !== 0)
                console.warn("lucent-config:", message)
            root.done(group, code === 0, args)
            Qt.callLater(root._next)
        }
    }
}
