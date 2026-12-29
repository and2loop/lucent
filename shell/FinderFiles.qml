// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Io

Item {
    id: root

    property string request: ""
    property var normalize: t => String(t)
    readonly property bool searching: request !== "" && requestDone !== request

    property var found: []
    property int total: 0
    property int limit: 6
    readonly property int hidden: request !== "" && requestDone === request ? Math.max(0, total - found.length) : 0
    property string requestDone: ""
    property var inFlight: null

    readonly property var results: {
        if (request === "")
            return []
        if (requestDone === request)
            return found
        if (requestDone === "" || request.indexOf(requestDone) !== 0)
            return []
        var words = normalize(request).split(/\s+/).filter(p => p !== "")
        return found.filter(r => {
            var t = normalize(r.dirName + "/" + r.label)
            return words.every(p => t.indexOf(p) >= 0)
        })
    }

    onRequestChanged: {
        limit = 6
        launch()
    }
    Component.onCompleted: launch()

    function widen() {
        limit += 30
        launch()
    }

    function launch() {

        if (inFlight && inFlight.its === request && inFlight.asked === limit)
            return
        if (inFlight) {

            inFlight.cancelled = true
            inFlight.running = false
            inFlight = null
        }
        if (request === "") {
            found = []
            requestDone = ""
            return
        }
        inFlight = query.createObject(root, { its: request, asked: limit,
            command: [Paths.search, "search", "-n", String(limit), "--", request] })
        inFlight.running = true
    }

    function receive(its, text) {
        if (its !== request)
            return
        var items = [], overflow = 0
        try {
            var o = JSON.parse(text)
            items = o.results
            overflow = o.total
        } catch (e) {
            console.warn("FinderFiles: unreadable reply from lucent-search")
        }
        total = overflow
        found = items
        requestDone = its
    }

    Component {
        id: query
        Process {
            id: process
            property string its: ""
            property int asked: 0
            property bool cancelled: false
            stdout: StdioCollector {
                onStreamFinished: {
                    if (!process.cancelled)
                        root.receive(process.its, this.text)
                }
            }
            onExited: {
                if (root.inFlight === process)
                    root.inFlight = null
                process.destroy()
            }
        }
    }
}
