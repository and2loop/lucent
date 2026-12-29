// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: entry

    property bool isActive: false
    readonly property int breather: 120

    FileView {
        id: mark
        path: (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/lucent-entrance"
        blockLoading: true
        printErrors: false
    }
    FileView {
        id: still
        path: Theme.dirName + "/reduce-motion"
        blockLoading: true
        printErrors: false
    }
    Component.onCompleted: {
        var session = String(Quickshell.env("NIRI_SOCKET") || "")
        if (session === "" || String(mark.text()).trim() === session)
            return
        mark.setText(session)
        var v = String(still.text())
        isActive = !(still.loaded && Theme.asFlag(v))
    }
    Timer {
        interval: 1300
        running: entry.isActive
        onTriggered: entry.isActive = false
    }
}
