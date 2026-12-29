// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

QtObject {
    property int pause: 300
    property int firstStep: 600
    property int nextStep: 3000
    property int intervalMs: 150

    property string axis: ""
    property double last: 0
    property double lastStep: 0
    property real shiftX: 0
    property real shiftY: 0
    property real travelled: 0
    property real pixels: 0
    property bool notches: false
    property real accumulated: 0
    property int direction: 0

    property Wheel vertical: Wheel {}

    function receive(wheel) {
        var res = { columnList: 0, boxWidth: 0 }
        var x = wheel.angleDelta.x
        var y = wheel.angleDelta.y
        if (x === 0 && y === 0)
            return res
        var nowTime = Date.now()
        if (nowTime - last > pause) {
            axis = ""
            shiftX = 0
            shiftY = 0
            travelled = 0
            pixels = 0
            accumulated = 0
            direction = 0
        }
        last = nowTime

        if (axis === "") {
            shiftX += x
            shiftY += y
            travelled += Math.abs(x) + Math.abs(y)
            pixels += Math.abs(wheel.pixelDelta.x) + Math.abs(wheel.pixelDelta.y)
            var total = Math.abs(shiftX) + Math.abs(shiftY)

            notches = pixels === 0 || travelled < 10 * pixels
            if (total < 120)
                return res
            axis = Math.abs(shiftX) > Math.abs(shiftY) ? "x" : "y"
            x = shiftX
            y = shiftY
        }

        if (axis === "y") {
            res.boxWidth = vertical.steps({ angleDelta: Qt.point(0, y) })
            return res
        }

        var d = -x
        if (d === 0)
            return res
        if (accumulated !== 0 && (accumulated > 0) !== (d > 0))
            accumulated = 0
        accumulated += d
        var s = accumulated > 0 ? 1 : -1
        if (notches) {
            var n = Math.floor(Math.abs(accumulated) / 120)
            accumulated -= s * n * 120
            res.columnList = s * Math.min(3, n)
            return res
        }
        var threshold = s === direction ? nextStep : firstStep
        if (Math.abs(accumulated) < threshold)
            return res
        if (s === direction && nowTime - lastStep < intervalMs) {
            accumulated = s * threshold
            return res
        }
        accumulated = 0
        direction = s
        lastStep = nowTime
        res.columnList = s
        return res
    }
}
