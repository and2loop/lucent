// SPDX-License-Identifier: GPL-3.0-or-later
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Application names in the interface language, which may differ from the
// system locale that Quickshell reads desktop files with.
Singleton {
    id: root

    property var names: Object.create(null)
    readonly property string language: I18n.language
    onLanguageChanged: again.restart()

    // Quickshell watches every parent of the application directories, the home
    // folder among them, and scans again whenever a file appears
    // in any of them. Only a real change in the installed set is passed on.
    property int revision: 0
    property string _installed: ""
    property string _asked: ""
    function _signature() {
        var list = DesktopEntries.applications.values
        var parts = []
        for (var i = 0; i < list.length; i++)
            parts.push(list[i].id + "\t" + list[i].name + "\t" + list[i].icon + "\t" + list[i].startupClass)
        return parts.sort().join("\n")
    }
    Connections {
        target: DesktopEntries.applications
        function onValuesChanged() { again.restart() }
    }

    function of(entry) {
        return entry ? (names[entry.id] || entry.name || "") : ""
    }

    Timer {
        id: again
        interval: 200
        running: true
        onTriggered: {
            if (query.running) {
                restart()
                return
            }
            var now = root._signature()
            if (now !== root._installed) {
                root._installed = now
                root.revision++
            }
            if (root.language + "\n" + now === root._asked)
                return
            root._asked = root.language + "\n" + now
            query.running = true
        }
    }
    Process {
        id: query
        command: [Paths.lucentConfig, "apps", "names", root.language]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    var found = JSON.parse(text)
                    var map = Object.create(null)
                    for (var id in found)
                        map[id] = found[id]
                    root.names = map
                } catch (e) {
                }
            }
        }
    }
}
