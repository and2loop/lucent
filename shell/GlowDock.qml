// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: glow

    required property var centers
    required property var tones
    required property real pos
    required property real intensity
    required property real cornerRadius

    readonly property int margin: 28
    x: -margin
    y: -margin
    width: (parent ? parent.width : 0) + 2 * margin
    height: (parent ? parent.height : 0) + 2 * margin
    visible: intensity > 0.004

    readonly property color tone: {
        var n = centers.length
        var i = 0
        while (i < n - 2 && pos >= centers[i + 1])
            i++
        var f = n > 1 ? (pos - centers[i]) / Math.max(1, centers[i + 1] - centers[i]) : 0
        var w = Math.max(0, Math.min(1, (f - 0.25) * 2))
        w = w < 0.5 ? 2 * w * w : 1 - Math.pow(-2 * w + 2, 2) / 2
        var a = tones[i] ?? Theme.systemGlow
        var b = tones[Math.min(n - 1, i + 1)] ?? a
        return Qt.rgba(a.r + (b.r - a.r) * w, a.g + (b.g - a.g) * w, a.b + (b.b - a.b) * w, 1)
    }

    ShaderEffect {
        anchors.fill: parent
        readonly property size sizePx: Qt.size(width, height)
        readonly property vector4d box: Qt.vector4d(glow.margin, glow.margin, width - 2 * glow.margin, height - 2 * glow.margin)
        readonly property real cornerRadius: glow.cornerRadius
        readonly property real center: glow.margin + glow.pos
        readonly property real intensity: glow.intensity
        readonly property real night: Theme.night ? 1 : 0
        readonly property color tone: glow.tone
        fragmentShader: "shaders/glow.frag.qsb"
    }
}
