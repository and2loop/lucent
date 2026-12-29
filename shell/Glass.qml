// SPDX-License-Identifier: GPL-3.0-or-later
// The glass pane behind panels, cards and menus: gradient, rim, shadow and ripple.

import QtQuick
import QtQuick.Shapes

Item {
    id: glass

    property real cornerRadius: 22
    property bool attached: false
    property bool edge: false
    property bool barShadow: false
    property int elevation: 2
    property bool revive: true
    property bool hasShadow: true
    property real alpha: Theme.panelOpacity
    property real shadowScale: 1
    property real shadowStrength: 1

    readonly property bool over: pointer.hovered
    readonly property real pointerX: pointer.point.position.x
    readonly property bool motion: !Theme.reduceMotion
    readonly property bool useShaders: !Theme.noShaders

    property real focusX: width / 2
    property real isActive: (pointer.hovered && revive && motion) ? 1 : 0
    Behavior on isActive {
        enabled: glass.motion
        NumberAnimation {
            duration: glass.isActive < 0.5 ? Theme.durShort : Theme.durLong
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
    }

    property real contentAlpha: 1
    property real contentRaise: 0
    property real shadowAlpha: 1

    default property alias content: layerContent.data

    function ripple(x, y) {
        if (!motion)
            return
        if (useShaders) {
            effect.rippleCenter = Qt.point(x, y)
            rippleAnimation.restart()
        } else {
            plainRipple.x = x - plainRipple.width / 2
            plainRipple.y = y - plainRipple.height / 2
            plainRippleAnimation.restart()
        }
    }

    HoverHandler {
        id: pointer
        onPointChanged: {
            if (hovered && glass.revive && glass.motion)
                glass.focusX = point.position.x
        }
    }

    ShaderEffect {
        id: shadowTint
        readonly property real margin: 48
        readonly property real strength: (glass.elevation <= 1 ? 0.6 : 1) * glass.shadowStrength
        property real spread: glass.shadowScale
        visible: glass.hasShadow && glass.useShaders
        opacity: glass.shadowAlpha
        Behavior on opacity {
            enabled: glass.motion
            NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }
        x: -margin
        y: -margin
        width: glass.width + 2 * margin
        height: glass.height + 2 * margin
        fragmentShader: "shaders/shadowTint.frag.qsb"

        property size sizePx: Qt.size(width, height)
        property rect box: Qt.rect(margin, margin, glass.width, glass.height)
        property real cornerRadius: glass.attached ? 0 : glass.cornerRadius
        property color shadowTint: glass.barShadow
            ? (Theme.night ? Qt.rgba(0.0, 8 / 255, 18 / 255, 0.34) : Qt.rgba(20 / 255, 60 / 255, 80 / 255, 0.16))
            : (Theme.night ? Qt.rgba(0.004, 0.024, 0.04, 0.5 * strength) : Qt.rgba(0.02, 0.12, 0.2, 0.17 * strength))
        property color glow: Qt.alpha(Qt.tint(Theme.aeroBlue, Theme.tintGlow), (Theme.night ? 0.14 : 0.22) * strength)
        property real edgeCurve: glass.edge ? 1 : 0
        property real pasted: glass.attached ? 1 : 0
        property real soft: glass.barShadow ? 1 : 0
    }

    Rectangle {
        visible: !glass.useShaders && !glass.edge
        anchors.fill: parent
        radius: glass.attached ? 0 : glass.cornerRadius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.material(Qt.alpha(Theme.waterTop, glass.alpha), Theme.waterTop) }
            GradientStop { position: Theme.glassMidpoint; color: Theme.material(Qt.alpha(Theme.waterMid, glass.alpha), Theme.waterMid) }
            GradientStop { position: 1.0; color: Theme.material(Qt.alpha(Theme.waterBottom, glass.alpha), Theme.waterBottom) }
        }
    }

    ShaderEffect {
        id: effect
        anchors.fill: parent
        visible: glass.useShaders
        fragmentShader: "shaders/glass.frag.qsb"

        property size sizePx: Qt.size(glass.width, glass.height)
        property real cornerRadius: glass.cornerRadius
        property real pasted: glass.attached ? 1 : 0
        property real night: Theme.night ? 1 : 0
        property real mx: glass.motion && glass.revive ? glass.focusX : glass.width / 2
        property real isActive: glass.isActive
        property real rippleProgress: -1
        property point rippleCenter: Qt.point(0, 0)
        property real lensStrength: Theme.lensStrength
        property real opaque: Theme.reduceTransparency ? 1 : 0
        property real density: glass.alpha
        property color topColor: Theme.waterTop
        property color middleColor: Theme.waterMid
        property color bottomColor: Theme.waterBottom
        property color cAccent: Theme.aeroBlue
        property color cText: Theme.text
        property real edgeCurve: glass.edge ? 1 : 0

        NumberAnimation {
            id: rippleAnimation
            target: effect
            property: "rippleProgress"
            from: 0
            to: 1
            duration: 680
            onFinished: effect.rippleProgress = -1
        }
    }

    Loader {
        anchors.fill: parent
        active: !glass.useShaders && glass.edge
        visible: active
        sourceComponent: Shape {
            id: edgeShape
            preferredRendererType: Shape.CurveRenderer
            readonly property real w: width
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0; y1: 0
                    x2: 0; y2: 33
                    GradientStop { position: 0.0; color: Theme.material(Qt.alpha(Theme.waterTop, glass.alpha), Theme.waterTop) }
                    GradientStop { position: Theme.glassMidpoint; color: Theme.material(Qt.alpha(Theme.waterMid, glass.alpha), Theme.waterMid) }
                    GradientStop { position: 1.0; color: Theme.material(Qt.alpha(Theme.waterBottom, glass.alpha), Theme.waterBottom) }
                }
                PathSvg {
                    path: "M0 0 H" + edgeShape.w + " V46 C" + edgeShape.w + " 38 "
                        + (edgeShape.w - 6) + " 33 " + (edgeShape.w - 18) + " 33 H18 C6 33 0 38 0 46 Z"
                }
            }
            ShapePath {
                strokeWidth: 1
                strokeColor: Theme.glassBorder
                fillColor: "transparent"
                PathSvg {
                    path: "M0 46 C0 38 6 33 18 33 H" + (edgeShape.w - 18) + " C"
                        + (edgeShape.w - 6) + " 33 " + edgeShape.w + " 38 " + edgeShape.w + " 46"
                }
            }
        }
    }

    Item {
        anchors.fill: parent
        visible: !glass.useShaders && !glass.edge

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: glass.attached ? 0 : Math.max(0, glass.cornerRadius - 1)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.lensTop }
                GradientStop { position: 0.44; color: Theme.lensCut }
                GradientStop { position: 0.48; color: "transparent" }
                GradientStop { position: 1.0; color: Theme.lensCaustic }
            }
        }
        Rectangle {
            visible: !glass.attached
            anchors.fill: parent
            radius: glass.cornerRadius
            color: "transparent"
            border.width: 1
            border.color: Theme.glassHairline
        }
        Rectangle {
            visible: !glass.attached
            anchors.fill: parent
            anchors.margins: 1
            radius: Math.max(0, glass.cornerRadius - 1)
            color: "transparent"
            border.width: 1
            border.color: Theme.glassBorder
        }
        Rectangle {
            visible: glass.attached
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Theme.glassBorder
        }

        Item {
            anchors.fill: parent
            anchors.margins: 1
            clip: true
            Rectangle {
                id: plainRipple
                width: 20
                height: 20
                radius: 10
                opacity: 0
                color: Theme.accentSoft
                border.width: 1.5
                border.color: Qt.alpha(Theme.aeroBlue, 0.72)
                ParallelAnimation {
                    id: plainRippleAnimation
                    NumberAnimation { target: plainRipple; property: "scale"; from: 0.4; to: 4.8; duration: 680; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1] }
                    NumberAnimation { target: plainRipple; property: "opacity"; from: 0.85; to: 0; duration: 680; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.16, 1, 0.3, 1, 1, 1] }
                }
            }
        }
    }

    Item {
        id: layerContent
        anchors.fill: parent
        opacity: glass.contentAlpha
        transform: Translate { y: glass.contentRaise }
    }
}
