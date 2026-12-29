// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property bool active: !Theme.noSounds
    readonly property real volume: 0.32
    readonly property int cooldownHover: 75
    property real lastHover: 0

    function order(label) {
        return [Paths.pwPlay, "--volume", String(volume), "--media-role", "Notification",
            Paths.sounds + "/" + label + ".wav"]
    }

    function playSound(label) {
        if (!active)
            return
        if (label === "hover") {
            if (Theme.noHover)
                return
            var nowTime = Date.now()
            if (nowTime - lastHover < cooldownHover || hoverArea.running)
                return
            lastHover = nowTime
            hoverArea.command = order(label)
            hoverArea.running = true
            return
        }
        for (var i = 0; i < gaps.length; i++) {
            if (!gaps[i].running) {
                gaps[i].command = order(label)
                gaps[i].running = true
                return
            }
        }
    }

    Process { id: hoverArea }
    Process { id: p1 }
    Process { id: p2 }
    Process { id: p3 }
    readonly property var gaps: [p1, p2, p3]
}
