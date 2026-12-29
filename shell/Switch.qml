// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: sw

    property bool isActive: false
    property bool isOccupied: false
    property string label: ""
    property color activeColor: Theme.toggleOn
    signal change(bool val)

    function toggle() {
        if (isOccupied)
            return
        Sounds.playSound("toggle")
        change(!isActive)
    }
    activeFocusOnTab: true
    Keys.onSpacePressed: toggle()
    Keys.onReturnPressed: toggle()
    Keys.onEnterPressed: toggle()
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checkable: true
    Accessible.checked: isActive
    Accessible.focusable: true
    Accessible.description: I18n.t(isOccupied ? "status.loading" : (isActive ? "status.on" : "status.off"))
    Accessible.onToggleAction: toggle()
    Accessible.onPressAction: toggle()

    implicitWidth: 40
    implicitHeight: 22

    readonly property real targetValue: isActive ? 20 : 2
    property bool isReady: false
    Component.onCompleted: {
        ball.x = targetValue
        isReady = true
    }
    onTargetValueChanged: {
        if (!isReady)
            return
        drop.stop()
        if (Theme.reduceMotion) {
            ball.x = targetValue
            ball.boxWidth = 1
            ball.boxHeight = 1
            return
        }
        middle.to = (ball.x + targetValue) / 2
        past.to = targetValue + (targetValue > ball.x ? 1 : -1)
        end.to = targetValue
        drop.start()
    }
    SequentialAnimation {
        id: drop
        ParallelAnimation {
            NumberAnimation { id: middle; target: ball; property: "x"; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
            NumberAnimation { target: ball; property: "boxWidth"; to: 1.42; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
            NumberAnimation { target: ball; property: "boxHeight"; to: 0.82; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
        ParallelAnimation {
            NumberAnimation { id: past; target: ball; property: "x"; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveBounce }
            NumberAnimation { target: ball; property: "boxWidth"; to: 0.90; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            NumberAnimation { target: ball; property: "boxHeight"; to: 1.06; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }
        ParallelAnimation {
            NumberAnimation { id: end; target: ball; property: "x"; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            NumberAnimation { target: ball; property: "boxWidth"; to: 1; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            NumberAnimation { target: ball; property: "boxHeight"; to: 1; duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }
    }
    opacity: isOccupied || !enabled ? 0.6 : 1
    scale: zone.pressed && !Theme.reduceMotion ? 0.93 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveBounce }
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width + 8
        height: parent.height + 8
        radius: height / 2
        color: Theme.hoverSoft
        opacity: zone.containsMouse && !sw.isOccupied ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durTone }
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: parent.width + 8
        height: parent.height + 8
        radius: height / 2
        color: Qt.alpha(sw.activeColor, Theme.night ? 0.40 : 0.34)
        opacity: sw.isActive ? 0.52 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durShort }
        }
    }

    Relief {
        anchors.fill: parent
        radius: height / 2
        base: sw.activeColor
        edge: Theme.night ? Qt.alpha(Theme.mix(sw.activeColor, Theme.glowWhite, 0.6), 0.75)
                          : Theme.mix(sw.activeColor, Theme.shadowBlack, 0.28)
        isOn: true
        isHovered: zone.containsMouse || sw.activeFocus
        sunken: zone.pressed
        flat: sw.isOccupied || !sw.enabled
        opacity: sw.isActive ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durShort }
        }
    }
    Rectangle {
        id: gap
        anchors.fill: parent
        radius: height / 2
        border.width: 1
        border.color: Theme.controlBorder
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.tubeTop }
            GradientStop { position: 1.0; color: Theme.tubeBottom }
        }
        opacity: !sw.isActive ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durShort }
        }
        Rectangle {
            x: 8
            y: parent.height - 1.5
            width: parent.width - 16
            height: 1
            color: Theme.tubeLip
        }
    }

    Rectangle {
        x: ball.x
        y: ball.y + 1.5
        width: 16
        height: 16
        radius: 8
        color: Theme.knobShadow
        transform: Scale { origin.x: 8; origin.y: 8; xScale: ball.boxWidth; yScale: ball.boxHeight }
    }
    Rectangle {
        id: ball
        property real boxWidth: 1
        property real boxHeight: 1
        x: 2
        y: 3
        transform: Scale { origin.x: 8; origin.y: 8; xScale: ball.boxWidth; yScale: ball.boxHeight }
        width: 16
        height: 16
        radius: 8
        border.width: 1
        // At night the lit track is pale: a solid dark rim keeps the knob apart.
        border.color: !sw.isActive ? Theme.tubeBorder
            : Theme.night ? Theme.mix(sw.activeColor, Theme.shadowBlack, 0.62)
            : Qt.alpha(Theme.mix(sw.activeColor, Theme.shadowBlack, 0.45), 0.45)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.glowWhite }
            GradientStop { position: 0.65; color: Theme.mix(sw.isActive ? sw.activeColor : Theme.aeroBlue, Theme.glowWhite, 0.86) }
            GradientStop { position: 1.0; color: Theme.mix(sw.isActive ? sw.activeColor : Theme.aeroBlue, Theme.glowWhite, 0.68) }
        }
        Rectangle {
            x: 3.5
            y: 1.5
            width: 9
            height: 4.5
            radius: 2.25
            color: Theme.knobShine
        }
    }

    MouseArea {
        id: zone
        anchors.fill: parent
        anchors.margins: -4
        hoverEnabled: true
        enabled: !sw.isOccupied
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggle()
    }
    FocusRing {
        display: sw.activeFocus
        cornerRadius: sw.height / 2
    }
}
