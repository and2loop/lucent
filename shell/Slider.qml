// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: des

    property string label: ""
    property color paddingColor: Theme.aeroBlue
    property real fromValue: 0
    property real until: 100
    property real val: 50
    property string suffix: "%"
    property bool compact: false
    signal move(real v)
    signal release(real v)

    Wheel {
        id: wheel
    }

    readonly property real frac: Math.max(0, Math.min(1, (val - fromValue) / (until - fromValue)))

    function adjust(v) {
        v = Math.max(fromValue, Math.min(until, v))
        move(v)
        release(v)
    }

    // In a page that scrolls, the wheel belongs to the page until the pointer is
    // moved on purpose over the slider: one that slides under a resting pointer,
    // or the small shake of turning the wheel, must not change the value.
    property Flickable page: null
    readonly property bool pageScrolls: page !== null && page.contentHeight > page.height
    property bool wheelIsOurs: false
    property var restingAt: null
    property double pageMoved: 0
    Component.onCompleted: {
        var item = parent
        while (item && !(item instanceof Flickable))
            item = item.parent
        page = item
    }
    Connections {
        target: des.page
        function onContentYChanged() {
            des.wheelIsOurs = false
            des.restingAt = null
            des.pageMoved = Date.now()
        }
    }
    function pointerAt(place) {
        if (restingAt === null)
            restingAt = place
        else if (Date.now() - pageMoved > 300 && Math.hypot(place.x - restingAt.x, place.y - restingAt.y) > 8)
            wheelIsOurs = true
    }

    activeFocusOnTab: true
    Keys.onPressed: event => {
        var r = until - fromValue
        if (event.key === Qt.Key_Left)
            adjust(val - r * 0.05)
        else if (event.key === Qt.Key_Right)
            adjust(val + r * 0.05)
        else if (event.key === Qt.Key_PageDown)
            adjust(val - r * 0.10)
        else if (event.key === Qt.Key_PageUp)
            adjust(val + r * 0.10)
        else if (event.key === Qt.Key_Home)
            adjust(fromValue)
        else if (event.key === Qt.Key_End)
            adjust(until)
        else
            return
        event.accepted = true
    }
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Accessible.description: Math.round(val) + " " + suffix
    Accessible.focusable: true
    Accessible.onIncreaseAction: adjust(val + (until - fromValue) * 0.05)
    Accessible.onDecreaseAction: adjust(val - (until - fromValue) * 0.05)

    width: parent ? parent.width : 0
    implicitHeight: compact ? 30 : 44
    property int thickness: compact ? 18 : 10
    property int diameter: compact ? 22 : 18

    Label {
        visible: !des.compact
        x: 2
        y: 2
        text: des.label
    }
    Label {
        visible: !des.compact
        anchors.right: parent.right
        anchors.rightMargin: 2
        y: 3
        kindName: "meta"
        mono: true
        color: Theme.link
        text: Math.round(des.val) + " " + des.suffix
    }

    Tooltip {
        goal: lane
        isHovered: des.compact && zone.containsMouse && !zone.pressed
        label: des.label + " · " + Math.round(des.val) + " " + des.suffix
    }

    Item {
        id: lane
        x: 2
        y: des.compact ? (des.height - height) / 2 : 26
        width: des.width - 4
        height: des.thickness

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            border.width: 1
            border.color: Theme.controlBorder
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.tubeTop }
                GradientStop { position: 1.0; color: Theme.tubeBottom }
            }
            Rectangle {
                x: 4
                y: parent.height - 2
                width: Math.max(0, parent.width - 8)
                height: 1
                color: Theme.tubeLip
            }
        }

        Rectangle {
            width: Math.max(10, ball.x + ball.width / 2)
            height: parent.height
            radius: height / 2
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.mix(des.paddingColor, Theme.glowWhite, 0.45) }
                GradientStop { position: 0.48; color: Theme.mix(des.paddingColor, Theme.glowWhite, 0.14) }
                GradientStop { position: 0.52; color: des.paddingColor }
                GradientStop { position: 1.0; color: Theme.mix(des.paddingColor, Theme.glowWhite, 0.25) }
            }
            Rectangle {
                x: 3
                y: 1
                width: Math.max(0, parent.width - 6)
                height: 1
                radius: 0.5
                color: Theme.strongGlow
            }
        }

        Rectangle {
            x: ball.x
            y: ball.y + 2
            width: ball.width
            height: ball.height
            radius: width / 2
            color: Theme.night ? Theme.shadowLane : Qt.alpha(Theme.mix(des.paddingColor, Theme.shadowBlack, 0.35), 0.28)
        }

        Rectangle {
            id: ball
            width: des.diameter
            height: des.diameter
            radius: width / 2
            x: des.frac * (lane.width - width)
            y: (lane.height - height) / 2
            border.width: 1
            border.color: Theme.night ? Theme.knobBorder : Qt.alpha(Theme.mix(des.paddingColor, Theme.shadowBlack, 0.45), 0.38)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.glowWhite }
                GradientStop { position: 0.58; color: Theme.mix(des.paddingColor, Theme.glowWhite, 0.84) }
                GradientStop { position: 1.0; color: Theme.mix(des.paddingColor, Theme.glowWhite, 0.56) }
            }
            Rectangle {
                x: (parent.width - width) / 2
                y: 2
                width: parent.width - 8
                height: 5
                radius: 2.5
                color: Theme.knobShine
            }
        }

        MouseArea {
            id: zone
            anchors.fill: parent
            anchors.margins: -10
            hoverEnabled: des.compact || des.page !== null
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            function valueAt(mx) {
                var f = Math.max(0, Math.min(1, (mx - 10 - ball.width / 2) / (lane.width - ball.width)))
                return des.fromValue + f * (des.until - des.fromValue)
            }
            onPressed: mouse => des.move(valueAt(mouse.x))
            onExited: {
                des.wheelIsOurs = false
                des.restingAt = null
            }
            onPositionChanged: mouse => {
                des.pointerAt(mapToItem(null, mouse.x, mouse.y))
                if (pressed)
                    des.move(valueAt(mouse.x))
            }
            onReleased: mouse => des.release(valueAt(mouse.x))
            onWheel: wheelEvent => {
                if ((des.pageScrolls && !des.wheelIsOurs) || Math.abs(wheelEvent.angleDelta.x) > Math.abs(wheelEvent.angleDelta.y)) {
                    wheelEvent.accepted = false
                    return
                }
                wheelEvent.accepted = true
                var n = wheel.steps(wheelEvent)
                if (n === 0)
                    return
                des.adjust(des.val + n * (des.until - des.fromValue) * 0.05)
            }
        }
        FocusRing {
            display: des.activeFocus
            cornerRadius: des.thickness / 2
            slack: 6
        }
    }
}
