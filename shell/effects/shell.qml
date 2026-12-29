// SPDX-License-Identifier: GPL-3.0-or-later


import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Full-screen effects in a process of their own, so they never stall the shell.
// lucent-mode starts it when one is due; it quits after a minute without work.
ShellRoot {
    id: root

    Timer {
        interval: 60000
        running: root.asked === null
        onTriggered: Qt.quit()
    }

    property var asked: null
    property int set: 0
    property int finishedCount: 0
    readonly property var displays: asked === null ? []
        : Quickshell.screens.filter(s => asked.outputName === "" || s.name === asked.outputName)

    function begin(p) {
        if (asked !== null)
            return false
        set = 0
        finishedCount = 0
        readyFile.path = p.readyFile
        asked = p
        limit.restart()
        return true
    }

    function cancel(fileName) {
        if (asked !== null && asked.readyFile === fileName)
            finish()
    }
    function finish() {
        limit.stop()
        asked = null
    }
    function isPlaced() {
        if (++set === displays.length)
            readyFile.setText(String(Date.now()) + "\n")
    }
    function finished() {
        if (++finishedCount >= displays.length)
            Qt.callLater(finish)
    }

    IpcHandler {
        target: "effect"
        function ping(): bool {
            return true
        }
        function cancel(readyFile: string): void {
            root.cancel(readyFile)
        }
        function wave(x: int, y: int, readyFile: string, reduced: bool): bool {
            return root.begin({ kindName: "wave", x: x, y: y, outputName: "", readyFile: readyFile, reduced: reduced })
        }
        function ripple(x: int, y: int, outputName: string, readyFile: string): bool {
            return root.begin({ kindName: "ripple", x: x, y: y, outputName: outputName, readyFile: readyFile, reduced: false })
        }
        function horizon(day: string, night: string, dawns: bool, readyFile: string, reduced: bool): bool {
            return root.begin({ kindName: "horizon", day: day, night: night, dawns: dawns, outputName: "", readyFile: readyFile, reduced: reduced })
        }
    }

    FileView {
        id: readyFile
        printErrors: false
        blockWrites: true
    }

    Timer {
        id: limit
        interval: 3500
        onTriggered: root.finish()
    }

    Variants {
        model: root.asked !== null && root.asked.kindName !== "horizon" ? root.displays : []
        PanelWindow {
            id: sheetLayer
            required property var modelData
            readonly property var p: root.asked
            readonly property bool isWave: p !== null && p.kindName === "wave"
            readonly property bool reduced: p !== null && p.reduced
            property real progress: 0

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "lucent-effects"
            mask: Region {}

            ScreencopyView {
                id: photo
                anchors.fill: parent
                captureSource: sheetLayer.screen
                live: false
                paintCursor: false

                visible: sheetLayer.reduced
                opacity: 1 - sheetLayer.progress
                onHasContentChanged: if (hasContent) noticeMsg.start()
            }
            ShaderEffectSource {
                id: texture
                sourceItem: sheetLayer.reduced ? null : photo
                hideSource: true
                live: true
                visible: false
            }
            ShaderEffect {
                anchors.fill: parent
                visible: !sheetLayer.reduced && photo.hasContent
                property var photo: texture
                property real progress: sheetLayer.progress
                property real kindName: sheetLayer.isWave ? 0 : 1
                property size sizePx: Qt.size(width, height)

                property point origin: sheetLayer.p === null ? Qt.point(0, 0)
                    : (sheetLayer.p.x > 0 || sheetLayer.p.y > 0 ? Qt.point(sheetLayer.p.x, sheetLayer.p.y)
                    : (sheetLayer.isWave ? Qt.point(25, 17) : Qt.point(width - 190, 90)))
                fragmentShader: "screen.frag.qsb"
            }

            Timer {
                id: noticeMsg
                interval: 32
                onTriggered: {
                    root.isPlaced()
                    travelled.start()
                }
            }
            SequentialAnimation {
                id: travelled

                PauseAnimation { duration: sheetLayer.isWave ? 160 : 0 }
                NumberAnimation {
                    target: sheetLayer; property: "progress"; from: 0; to: 1
                    duration: sheetLayer.reduced ? 240 : (sheetLayer.isWave ? 760 : 1100)
                    easing.type: sheetLayer.isWave && !sheetLayer.reduced ? Easing.InOutQuad : Easing.Linear
                }
                ScriptAction { script: root.finished() }
            }
        }
    }

    Variants {
        model: root.asked !== null && root.asked.kindName === "horizon" ? root.displays : []
        PanelWindow {
            id: sky
            required property var modelData
            readonly property var p: root.asked
            readonly property bool reduced: p !== null && p.reduced
            property real progress: 0
            property bool notified: false

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Bottom
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "lucent-horizon"
            mask: Region {}

            readonly property bool loaded: day.status === Image.Ready && night.status === Image.Ready
            onLoadedChanged: if (loaded) settle.start()

            Image {
                id: day
                anchors.fill: parent
                source: sky.p === null ? "" : "file://" + sky.p.day
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: sky.width
                asynchronous: true
                visible: sky.reduced && sky.loaded
                opacity: sky.p !== null && sky.p.dawns ? sky.progress : 1
                z: sky.p !== null && sky.p.dawns ? 1 : 0
            }
            Image {
                id: night
                anchors.fill: parent
                source: sky.p === null ? "" : "file://" + sky.p.night
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: sky.width
                asynchronous: true
                visible: sky.reduced && sky.loaded
                opacity: sky.p !== null && !sky.p.dawns ? sky.progress : 1
                z: sky.p !== null && !sky.p.dawns ? 1 : 0
            }
            ShaderEffectSource { id: dayTexture; sourceItem: sky.reduced ? null : day; hideSource: true; visible: false }
            ShaderEffectSource { id: nightTexture; sourceItem: sky.reduced ? null : night; hideSource: true; visible: false }
            ShaderEffect {
                anchors.fill: parent
                visible: !sky.reduced && sky.loaded
                property var day: dayTexture
                property var night: nightTexture
                property real progress: sky.progress
                property real dawns: sky.p !== null && sky.p.dawns ? 1 : 0
                fragmentShader: "horizon.frag.qsb"
            }

            Timer {
                id: settle
                interval: 48
                onTriggered: {
                    root.isPlaced()
                    rise.start()
                }
            }
            SequentialAnimation {
                id: rise

                PauseAnimation { duration: 250 }
                NumberAnimation { target: sky; property: "progress"; from: 0; to: 1; duration: sky.reduced ? 240 : 1500 }
                PauseAnimation { duration: 150 }
                ScriptAction { script: root.finished() }
            }
        }
    }
}
