// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Rectangle {
    id: ctl

    property string kindName: "play"
    property bool main: false
    property bool sounds: false
    property bool isActive: true
    property string label: ""
    property bool byKeyboard: true
    property bool hasSound: true
    property color flatInk: Theme.link
    signal pressed

    function pushDown() {
        if (!isActive)
            return
        if (hasSound)
            Sounds.playSound("toggle")
        pressed()
    }
    activeFocusOnTab: byKeyboard && isActive
    Keys.onReturnPressed: pushDown()
    Keys.onEnterPressed: pushDown()
    Keys.onSpacePressed: pushDown()
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: byKeyboard && isActive
    Accessible.onPressAction: pushDown()

    readonly property color ink: main ? Theme.textOnAccent : flatInk

    width: main ? 40 : 32
    height: width
    radius: width / 2
    opacity: isActive ? 1 : 0.4
    color: main ? "transparent"
        : (am.pressed ? Theme.pressed : (am.containsMouse && isActive ? Theme.hoverSoft : "transparent"))
    Relief {
        visible: ctl.main
        anchors.fill: parent
        radius: ctl.radius
        isOn: true
        isHovered: am.containsMouse || ctl.activeFocus
        sunken: am.pressed
        flat: !ctl.isActive
    }
    scale: am.pressed && !Theme.reduceMotion ? 0.93 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    Shape {
        visible: ctl.kindName === "play" && !ctl.sounds
        anchors.centerIn: parent
        width: 16
        height: 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: ctl.ink
            strokeWidth: 2
            fillColor: ctl.ink
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M4.5 2.5 L13 8 L4.5 13.5 Z" }
        }
    }

    Shape {
        visible: ctl.kindName === "play" && ctl.sounds
        anchors.centerIn: parent
        width: 16
        height: 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: ctl.ink
            strokeWidth: 2.4
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M5 3 L5 13 M11 3 L11 13" }
        }
    }

    Shape {
        visible: ctl.kindName === "previous"
        anchors.centerIn: parent
        width: 16
        height: 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: ctl.ink
            strokeWidth: 2
            fillColor: ctl.ink
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M13 3 L13 13 L5.5 8 Z M3 3 L3 13" }
        }
    }

    Shape {
        visible: ctl.kindName === "next"
        anchors.centerIn: parent
        width: 16
        height: 16
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: ctl.ink
            strokeWidth: 2
            fillColor: ctl.ink
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M3 3 L3 13 L10.5 8 Z M13 3 L13 13" }
        }
    }

    MouseArea {
        id: am
        anchors.fill: parent
        hoverEnabled: true
        enabled: ctl.isActive
        cursorShape: Qt.PointingHandCursor
        onEntered: if (ctl.hasSound) Sounds.playSound("hover")
        onClicked: ctl.pushDown()
    }
    FocusRing {
        display: ctl.activeFocus
        cornerRadius: ctl.radius
    }
}
