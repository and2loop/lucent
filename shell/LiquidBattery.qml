// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: liquid

    required property real until
    required property real deadline
    property real cornerRadius: 16

    readonly property bool motion: !Theme.reduceMotion
    readonly property real shake: 1.7
    property real seconds: 0
    property real level: 0

    function measure() {
        level = Math.max(0, Math.min(1, (until - Date.now()) / deadline))
    }
    Component.onCompleted: measure()
    onUntilChanged: measure()

    FrameAnimation {
        id: shakes
        running: liquid.motion && liquid.visible && liquid.seconds < liquid.shake
        onTriggered: {
            liquid.seconds = Math.min(liquid.shake, liquid.seconds + frameTime)
            liquid.measure()
        }
    }

    function untilNextSecond() {
        var r = Math.max(0, Math.round(until - Date.now())) % 1000
        return r < 100 ? r + 1000 : r
    }
    Timer {
        running: !shakes.running && liquid.visible && liquid.level > 0
        repeat: true
        onRunningChanged: if (running) interval = liquid.untilNextSecond()
        onTriggered: {
            liquid.measure()
            interval = liquid.untilNextSecond()
        }
    }

    ShaderEffect {
        anchors.fill: parent
        readonly property real u: Math.max(0, liquid.seconds - 0.08)
        readonly property real calm: {
            if (!liquid.motion)
                return 0
            var x = Math.max(0, Math.min(1, (liquid.seconds - 1.2) / (liquid.shake - 1.2)))
            return 1 - x * x * (3 - 2 * x)
        }
        readonly property real sway: calm * 1.25 * Math.exp(-u * 1.75) * Math.sin(u * 9.2)
        readonly property real curl: calm * 0.9 * Math.exp(-u * 2.3) * Math.sin(u * 15.5 + 0.6)
        readonly property real level: 0.8 * liquid.level
        readonly property real wavePhase: liquid.seconds
        readonly property real cornerRadius: liquid.cornerRadius
        readonly property real night: Theme.night ? 1 : 0
        readonly property size sizePx: Qt.size(width, height)
        readonly property color coral: Theme.coral
        fragmentShader: "shaders/liquid.frag.qsb"
    }
}
