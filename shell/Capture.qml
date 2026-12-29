// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "quickshell-capture"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region { item: frame }

    readonly property bool motion: !Theme.reduceMotion
    readonly property bool recordingScreen: ShellState.isRecording
        || NiriState.casts.some(function (c) { return c.is_active })

    readonly property rect origin: {
        var m = /^(-?\d+),(-?\d+) (\d+)x(\d+)$/.exec(ShellState.captureZone)
        return m ? Qt.rect(Number(m[1]) - screen.x, Number(m[2]) - screen.y, Number(m[3]), Number(m[4]))
            : Qt.rect(0, 0, width, height)
    }

    readonly property real ratio: Math.min(1, 260 / Math.max(1, photo.implicitWidth), 170 / Math.max(1, photo.implicitHeight))
    readonly property rect targetValue: Qt.rect(width - 18 - photo.implicitWidth * ratio, height - 18 - photo.implicitHeight * ratio,
        photo.implicitWidth * ratio, photo.implicitHeight * ratio)

    property real journey: 0
    property real outside: 0
    property real flash: 0

    function begin() {
        if (motion && !recordingScreen)
            flashAnimation.start()
        travelAnimation.start()
    }
    NumberAnimation {
        id: flashAnimation
        target: win
        property: "flash"
        from: Theme.night ? 0.35 : 0.75
        to: 0
        duration: 260
        easing.type: Easing.OutCubic
    }
    SequentialAnimation {
        id: travelAnimation
        NumberAnimation { target: win; property: "journey"; from: 0; to: 1; duration: win.motion ? 420 : 0; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.77, 0, 0.175, 1, 1, 1] }
        ScriptAction { script: wait.start() }
    }
    Timer {
        id: wait
        interval: 2300
        running: false
        onTriggered: outsideAnimation.start()
    }
    SequentialAnimation {
        id: outsideAnimation
        NumberAnimation { target: win; property: "outside"; to: 1; duration: 220; easing.type: Easing.OutCubic }
        ScriptAction { script: ShellState.hideCapture() }
    }

    Rectangle {
        id: frame
        readonly property real t: win.journey
        x: win.origin.x + (win.targetValue.x - win.origin.x) * t + (win.motion ? win.outside * (width + 18) : 0)
        y: win.origin.y + (win.targetValue.y - win.origin.y) * t
        width: win.origin.width + (win.targetValue.width - win.origin.width) * t
        height: win.origin.height + (win.targetValue.height - win.origin.height) * t
        opacity: (1 - win.outside) * (photo.status === Image.Ready ? 1 : 0)
        color: Theme.glowWhite
        radius: 8 * t
        Accessible.role: Accessible.Button
        Accessible.name: I18n.t("cap.open")
        Accessible.onPressAction: open()
        function open() {
            Launcher.open([Paths.search, "open", "--", ShellState.captureFile], "", I18n.t("cap.capture"))
            ShellState.hideCapture()
        }
        Image {
            id: photo
            anchors.fill: parent
            anchors.margins: 3 * frame.t
            source: "file://" + encodeURI(ShellState.captureFile).replace(/#/g, "%23").replace(/\?/g, "%3F")
            asynchronous: true
            cache: false
            smooth: true
            mipmap: true
            fillMode: Image.PreserveAspectCrop
            onStatusChanged: {
                if (status === Image.Ready)
                    win.begin()
                else if (status === Image.Error)
                    ShellState.hideCapture()
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: win.journey >= 1 && win.outside === 0
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onContainsMouseChanged: {
                if (win.journey < 1 || win.outside > 0)
                    return
                if (containsMouse)
                    wait.stop()
                else
                    wait.restart()
            }
            onClicked: frame.open()
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.glowWhite
        opacity: win.flash
        visible: opacity > 0
    }
}
