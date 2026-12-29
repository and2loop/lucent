// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: outputName

    property real fromValue: 0
    property real t: 0
    readonly property int durationMs: Theme.reduceMotion ? 150 : 320
    readonly property real presence: fromValue === 0 ? 1 : 1 - Math.min(1, t / (Theme.reduceMotion ? 150 : 140))
    readonly property real gap: {
        if (fromValue === 0 || Theme.reduceMotion)
            return 1
        var x = Math.max(0, Math.min(1, (t - 140) / 180))
        return 1 - (x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2)
    }

    NumberAnimation {
        id: advance
        target: outputName
        property: "t"
    }
    function startUp() {
        if (fromValue === 0) {
            advance.stop()
            t = 0
            return
        }
        advance.from = Math.max(0, Math.min(durationMs, Date.now() - fromValue))
        advance.to = durationMs
        advance.duration = Math.max(1, durationMs - advance.from)
        advance.restart()
    }
    onFromValueChanged: startUp()
    Component.onCompleted: startUp()
}
