// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

QtObject {
    property int notch: 120
    property int pause: 400
    property int maxPerEvent: 3

    property real accumulated: 0
    property double last: 0

    function steps(wheel) {
        var dy = wheel.angleDelta.y
        if (dy === 0)
            return 0
        var nowTime = Date.now()
        if (nowTime - last > pause || (accumulated !== 0 && (accumulated > 0) !== (dy > 0)))
            accumulated = 0
        last = nowTime
        accumulated += dy
        var n = accumulated > 0 ? Math.floor(accumulated / notch) : Math.ceil(accumulated / notch)
        accumulated -= n * notch
        return Math.max(-maxPerEvent, Math.min(maxPerEvent, n))
    }
    function restart() {
        accumulated = 0
        last = 0
    }
}
