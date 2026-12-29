// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Window

Rectangle {
    id: button

    required property string screenName
    readonly property bool isActive: ShellState.startOpen && ShellState.startScreen === screenName

    Component.onCompleted: ShellState.annotateButton("startMenu", screenName, button)

    readonly property bool disturb: ShellState.doNotDisturb
    readonly property bool awake: ShellState.lidMode
    readonly property bool dual: disturb && awake
    property color tone: disturb ? Theme.orbNoDisturb : (awake ? Theme.orbAmber : Theme.orbNormal)
    Behavior on tone {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    readonly property string label: {
        var parts = [I18n.t("orb.start")]
        if (disturb)
            parts.push(I18n.t("orb.do_not_disturb"))
        if (awake)
            parts.push(I18n.t("orb.awake"))
        return parts.join(" · ")
    }

    implicitWidth: 32
    implicitHeight: 26
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: isActive ? I18n.t("orb.menu_open") : ""
    Accessible.onPressAction: ShellState.pressStart(button.screenName)
    radius: height / 2
    color: area.pressed ? Theme.pressed : (isActive || area.containsMouse ? Theme.accentSoft : "transparent")
    border.width: isActive || area.containsMouse ? 1 : 0
    border.color: Theme.indicator
    scale: area.pressed && !Theme.reduceMotion ? 0.94 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    property real hoverGlow: (button.isActive || area.containsMouse) ? 1 : 0
    Behavior on hoverGlow {
        enabled: !Theme.reduceMotion
        NumberAnimation {
            duration: Theme.durTone
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
    }
    Rectangle {
        anchors.centerIn: orb
        width: 26
        height: width
        radius: width / 2
        color: button.tone
        opacity: (Theme.night ? 0.40 : 0.30) * button.hoverGlow
        visible: opacity > 0.01
    }

    // A shader, not a Shape: it paints on a cold start too. The plain gradient
    // only shows when shaders are off.
    Rectangle {
        id: orb
        anchors.centerIn: parent
        width: 22
        height: 22
        radius: width / 2
        antialiasing: true
        color: "transparent"
        gradient: Theme.noShaders ? flat : null

        Gradient {
            id: flat
            GradientStop { position: 0.0; color: Theme.mix(button.tone, Theme.glowWhite, 0.30) }
            GradientStop { position: 0.55; color: button.tone }
            GradientStop { position: 1.0; color: Theme.mix(button.tone, Theme.glowWhite, 0.25) }
        }
        ShaderEffect {
            anchors.fill: parent
            visible: !Theme.noShaders
            property color tone: button.tone
            property real night: Theme.night ? 1 : 0
            property real pixel: 2 / (width * Screen.devicePixelRatio)
            fragmentShader: "shaders/orb.frag.qsb"
        }
    }

    Item {
        anchors.centerIn: orb
        width: 14
        height: 14
        visible: button.disturb || button.awake
        IcoGlyph {
            y: 0.6
            width: 14
            height: 14
            thickness: 3.4
            color: Theme.orbGlyphEdge
            kindName: button.disturb ? "doNotDisturb" : "awake"
        }
        IcoGlyph {
            width: 14
            height: 14
            thickness: 2.3
            color: Theme.onOrb
            kindName: button.disturb ? "doNotDisturb" : "awake"
        }
    }

    Rectangle {
        x: orb.x + orb.width - width + 2
        y: orb.y + orb.height - height + 1
        width: 8.5
        height: width
        radius: width / 2
        color: Theme.orbGlyphEdge
        visible: button.dual
        Rectangle {
            anchors.centerIn: parent
            width: 7
            height: width
            radius: width / 2
            color: Theme.orbDot
            border.width: 1
            border.color: Theme.onOrb
        }
    }

    Tooltip {
        goal: button
        isHovered: area.containsMouse && !button.isActive
        label: button.label
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -(Theme.barTopMargin + 4)
        anchors.bottomMargin: -4
        anchors.leftMargin: -(Theme.barSideMargin + 10)
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        onClicked: ShellState.pressStart(button.screenName)
    }
}
