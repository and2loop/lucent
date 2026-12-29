// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

// Soft veil behind the clock and the user name of the lock and login screens. It
// measures the wallpaper under them and only shows when that part is too close
// to the ink: a dark picture by day, a bright one by night.
Item {
    id: veil

    required property string picture
    required property bool night
    property real unit: 1

    property real luminance: -1
    // 0 when the picture already gives enough contrast, 1 when it gives none.
    readonly property real need: luminance < 0 ? 0
        : Math.max(0, Math.min(1, night ? (luminance - 0.16) / 0.2 : (0.4 - luminance) / 0.2))

    width: 1700 * unit
    height: 800 * unit
    opacity: need
    Behavior on opacity {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }

    Shape {
        width: veil.width
        height: width
        preferredRendererType: Shape.CurveRenderer
        transform: Scale { yScale: veil.height / veil.width }
        ShapePath {
            id: glow
            readonly property real r: veil.width / 2
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: glow.r
                centerY: glow.r
                centerRadius: glow.r
                focalX: glow.r
                focalY: glow.r
                GradientStop { position: 0.0; color: Theme.lockscreenVeilClock }
                GradientStop { position: 0.35; color: Qt.alpha(Theme.lockscreenVeilClock, Theme.lockscreenVeilClock.a * 0.86) }
                GradientStop { position: 0.7; color: Qt.alpha(Theme.lockscreenVeilClock, Theme.lockscreenVeilClock.a * 0.36) }
                GradientStop { position: 1.0; color: Qt.alpha(Theme.lockscreenVeilClock, 0) }
            }
            PathAngleArc {
                centerX: glow.r
                centerY: glow.r
                radiusX: glow.r
                radiusY: glow.r
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    Image {
        id: sample
        source: veil.picture
        sourceSize.width: 64
        asynchronous: true
        visible: false
        onStatusChanged: if (status === Image.Ready) meter.requestPaint()
    }
    Canvas {
        id: meter
        width: 16
        height: 8
        opacity: 0
        renderStrategy: Canvas.Immediate
        onAvailableChanged: requestPaint()
        onImageLoaded: requestPaint()
        onPaint: {
            if (sample.status !== Image.Ready)
                return
            var w = sample.implicitWidth, h = sample.implicitHeight
            var ctx = getContext("2d")
            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(sample, w * 0.3, h * 0.14, w * 0.4, h * 0.38, 0, 0, width, height)
            var d = ctx.getImageData(0, 0, width, height).data
            // The canvas loads its own copy; until then there is nothing to measure.
            if (d[3] === 0)
                return
            var sum = 0
            for (var i = 0; i < d.length; i += 4)
                sum += 0.2126 * linear(d[i]) + 0.7152 * linear(d[i + 1]) + 0.0722 * linear(d[i + 2])
            veil.luminance = sum / (d.length / 4)
        }
        function linear(c) {
            var v = c / 255
            return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        }
    }
}
