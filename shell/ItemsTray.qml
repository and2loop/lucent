// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    id: root

    readonly property var patternRedundant: /(^|[^a-z])(nm[-_]applet|nm-tray|network-?manager-?applet|blueman(-tray|-applet|-manager)?)([^a-z]|$)|^(image:\/\/icon\/)?(nm-(signal|device|wwan|vpn|secure|no-connection|stage)|blueman)/i

    function isRedundant(it) {
        if (!it)
            return false
        var fields = [it.id, it.title, it.tooltipTitle, it.icon]
        for (var i = 0; i < fields.length; i++) {
            if (fields[i] && patternRedundant.test(String(fields[i])))
                return true
        }
        return false
    }

    readonly property var items: {
        var outputName = []
        var everything = SystemTray.items.values
        for (var i = 0; i < everything.length; i++) {
            if (!isRedundant(everything[i]))
                outputName.push(everything[i])
        }
        return outputName
    }
    readonly property int overflow: items.length

    readonly property bool attention: {
        for (var i = 0; i < items.length; i++) {
            if (items[i] && items[i].status === Status.NeedsAttention)
                return true
        }
        return false
    }
}
