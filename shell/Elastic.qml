// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

WheelHandler {
    id: root

    required property Flickable view
    property bool horizontal: false

    parent: view
    target: null
    blocking: false
    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
    onWheel: event => {
        var d = horizontal ? (event.pixelDelta.x || event.angleDelta.x * 0.4)
                           : (event.pixelDelta.y || event.angleDelta.y * 0.4)
        root.pushAside(d)
    }

    function pushAside(d) {
        if (d === 0 || Theme.reduceMotion)
            return
        var boxHeight = horizontal ? view.width : view.height
        var total = horizontal ? view.contentWidth : view.contentHeight
        if (total <= boxHeight + 1)
            return
        var first = horizontal ? view.originX : view.originY
        var targetValue = (horizontal ? view.contentX : view.contentY) - d
        if (targetValue >= first - 0.5 && targetValue <= first + total - boxHeight + 0.5)
            return
        outward.to = (d > 0 ? 1 : -1) * Math.max(8, Math.min(26, Math.abs(d) * 0.55))
        bounce.restart()
    }

    readonly property Translate travel: Translate {}
    readonly property SequentialAnimation _bounce: SequentialAnimation {
        id: bounce
        NumberAnimation { id: outward; target: root.travel; property: root.horizontal ? "x" : "y"; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        NumberAnimation { target: root.travel; property: root.horizontal ? "x" : "y"; to: 0; duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Component.onCompleted: view.contentItem.transform = travel
}
