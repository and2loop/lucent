// SPDX-License-Identifier: GPL-3.0-or-later

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: gray

    property bool isReady: false
    property bool confirmed: false
    property bool asked: false

    readonly property bool returning: sheetLayer.running && !asked

    readonly property bool isRecording: ShellState.isRecording || NiriState.casts.some(function (c) { return c.is_active })
    onIsRecordingChanged: if (isRecording) remove()

    function ask() {
        if (Theme.noShaders || Theme.reduceTransparency || isRecording)
            return
        asked = true
        confirmed = false
        finish.stop()
        if (!sheetLayer.running) {
            isReady = false
            sheetLayer.running = true
        } else if (isReady) {
            call("follow")
        }
    }

    function confirm() {
        if (!sheetLayer.running || !isReady)
            return false
        confirmed = true
        call("confirm")
        return true
    }

    function release() {
        if (!asked)
            return
        asked = false
        confirmed = false
        if (!sheetLayer.running)
            return
        if (isReady && !Theme.reduceMotion) {
            call("release")
            finish.restart()
        } else {
            sheetLayer.running = false
        }
    }
    function remove() {
        asked = false
        confirmed = false
        finish.stop()
        sheetLayer.running = false
    }

    function call(order) {
        Quickshell.execDetached([Paths.lucentGray, "ipc", String(sheetLayer.processId), order])
    }
    function receive(line) {
        if (line.indexOf("LUCENT-GRAY-READY") >= 0)
            isReady = true
    }

    Timer {
        id: finish
        interval: 900
        onTriggered: sheetLayer.running = false
    }
    Process {
        id: sheetLayer
        command: [Paths.lucentGray]
        environment: ({ LUCENT_GRAY_STILL: Theme.reduceMotion ? "1" : "0" })
        stdout: SplitParser { onRead: line => gray.receive(line) }
        stderr: SplitParser { onRead: line => gray.receive(line) }
        onExited: {
            gray.isReady = false
            gray.confirmed = false
        }
    }
}
