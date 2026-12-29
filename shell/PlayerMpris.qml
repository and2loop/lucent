// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Services.Mpris

QtObject {
    id: sel

    readonly property var items: Mpris.players.values
    readonly property int total: items.length
    property var selected: null
    property var remembered: null
    readonly property var player: {
        var l = items
        if (l.length === 0)
            return null
        if (selected && l.indexOf(selected) >= 0)
            return selected
        for (var i = 0; i < l.length; i++)
            if (l[i].isPlaying)
                return l[i]
        if (remembered && l.indexOf(remembered) >= 0)
            return remembered
        return l[0]
    }
    readonly property int idx: player ? Math.max(0, items.indexOf(player)) : 0
    readonly property bool sounds: player ? player.isPlaying : false
    onPlayerChanged: remember()
    onSoundsChanged: remember()

    function remember() {
        if (player && player.isPlaying)
            remembered = player
    }
    function move(d) {
        if (total < 2)
            return
        selected = items[(idx + d + total) % total]
    }
}
