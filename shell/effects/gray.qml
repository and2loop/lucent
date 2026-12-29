// SPDX-License-Identifier: GPL-3.0-or-later


import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root

    readonly property bool still: Quickshell.env("LUCENT_GRAY_STILL") === "1"
    property real p: 0
    property real presence: 1
    property bool confirmed: false
    property int covered: 0
    readonly property bool lid: covered >= Quickshell.screens.length

    function leave() {
        if (still || !lid) {
            Qt.quit()
            return
        }
        entry.stop()
        outputName.restart()
    }
    function begin() {
        if (still)
            p = 1
        else
            entry.restart()
    }

    IpcHandler {
        target: "gray"
        function release(): void { root.leave() }
        function follow(): void {
            outputName.stop()
            root.presence = 1
            root.confirmed = false
            cap.restart()
            if (root.lid)
                root.begin()
        }
        function confirm(): void {
            root.confirmed = true
            cap.restart()
        }
    }

    Timer {
        id: cap
        running: true
        interval: root.confirmed ? 20000 : 5000
        onTriggered: root.leave()
    }
    NumberAnimation {
        id: entry
        target: root
        property: "p"
        to: 1
        duration: 3000
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.3, 0, 0.5, 1, 1, 1]
    }
    SequentialAnimation {
        id: outputName
        ParallelAnimation {
            NumberAnimation { target: root; property: "p"; to: 0; duration: 350 }
            NumberAnimation { target: root; property: "presence"; to: 0; duration: 350; easing.type: Easing.InQuad }
        }
        ScriptAction { script: Qt.quit() }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: sheetLayer
            required property var modelData

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "lucent-effects"
            mask: Region {}

            ScreencopyView {
                id: photo
                anchors.fill: parent
                captureSource: sheetLayer.screen
                live: false
                paintCursor: false
                onHasContentChanged: if (hasContent) noticeMsg.start()
            }
            ShaderEffectSource {
                id: texture
                sourceItem: photo
                hideSource: true
                visible: false
            }
            ShaderEffect {
                anchors.fill: parent
                visible: photo.hasContent
                opacity: root.presence
                property var photo: texture
                property real progress: root.p
                fragmentShader: "gray.frag.qsb"
            }

            Timer {
                id: noticeMsg
                interval: 40
                onTriggered: {
                    if (++root.covered === Quickshell.screens.length) {
                        console.log("LUCENT-GRAY-READY")
                        root.begin()
                    }
                }
            }
        }
    }
}
