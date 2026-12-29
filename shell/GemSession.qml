// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes
import Quickshell.Widgets

Item {
    id: gem

    required property color baseDark
    required property color baseBright
    required property string kindName
    property bool isHovered: false
    property bool sunken: false
    property real iconSize: 15

    property real brightness: isHovered ? 1 : 0
    Behavior on brightness {
        enabled: !Theme.reduceMotion
        NumberAnimation {
            duration: Theme.durTone
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
    }

    Shape {
        anchors.centerIn: parent
        width: parent.width + 12
        height: width
        preferredRendererType: Shape.CurveRenderer
        opacity: (Theme.night ? 0.22 : 0.14) + (Theme.night ? 0.62 : 0.56) * gem.brightness
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: (gem.width + 12) / 2
                centerY: (gem.width + 12) / 2
                centerRadius: (gem.width + 12) / 2
                focalX: (gem.width + 12) / 2
                focalY: (gem.width + 12) / 2
                GradientStop { position: 0.0; color: Qt.alpha(gem.baseBright, 0.72) }
                GradientStop { position: 0.62; color: Qt.alpha(gem.baseBright, 0.34) }
                GradientStop { position: 0.84; color: Qt.alpha(gem.baseBright, 0.08) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            PathAngleArc {
                centerX: (gem.width + 12) / 2
                centerY: (gem.width + 12) / 2
                radiusX: (gem.width + 12) / 2
                radiusY: (gem.width + 12) / 2
                startAngle: 0
                sweepAngle: 360
            }
        }
    }

    ClippingRectangle {
        id: disc
        anchors.fill: parent
        radius: width / 2
        color: "transparent"

        Rectangle {
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: gem.sunken
                        ? Theme.mix(gem.baseDark, Theme.shadowBlack, 0.36)
                        : Theme.mix(gem.baseDark, Theme.shadowBlack, 0.24)
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTap }
                    }
                }
                GradientStop {
                    position: 0.48
                    color: gem.sunken
                        ? Theme.mix(gem.baseDark, Theme.shadowBlack, 0.22)
                        : Theme.mix(gem.baseDark, Theme.shadowBlack, 0.14)
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTap }
                    }
                }
                GradientStop {
                    position: 0.78
                    color: gem.sunken
                        ? gem.baseDark

                        : (gem.isHovered && gem.kindName !== "restart" && gem.kindName !== "quit" ? Theme.mix(gem.baseDark, gem.baseBright, 0.42) : Theme.mix(gem.baseDark, gem.baseBright, 0.24))
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTap }
                    }
                }
                GradientStop {
                    position: 1.0
                    color: gem.sunken
                        ? Theme.mix(gem.baseDark, gem.baseBright, 0.35)
                        : (gem.isHovered ? Theme.mix(gem.baseBright, Theme.glowWhite, 0.18) : gem.baseBright)
                    Behavior on color {
                        enabled: !Theme.reduceMotion
                        ColorAnimation { duration: Theme.durTap }
                    }
                }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: gem.brightness * 0.68
            visible: opacity > 0.01
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: gem.width / 2
                    centerY: gem.height * 1.02
                    centerRadius: gem.width * 0.30
                    focalX: gem.width / 2
                    focalY: gem.height * 1.04
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.mix(gem.baseBright, Theme.glowWhite, 0.44), 0.70) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                PathAngleArc {
                    centerX: gem.width / 2
                    centerY: gem.height / 2
                    radiusX: gem.width / 2
                    radiusY: gem.height / 2
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            opacity: gem.sunken ? 0.32 : 1
            Behavior on opacity {
                enabled: !Theme.reduceMotion
                NumberAnimation { duration: Theme.durTap }
            }
            ShapePath {
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: gem.width / 2; y1: 1.5
                    x2: gem.width / 2; y2: gem.height * 0.48
                    GradientStop { position: 0.0; color: Theme.domeTop }
                    GradientStop { position: 0.72; color: Theme.domeBottom }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                PathAngleArc {
                    centerX: gem.width / 2
                    centerY: gem.height * 0.25
                    radiusX: gem.width * 0.35
                    radiusY: gem.height * 0.21
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            visible: !gem.sunken
            ShapePath {
                strokeColor: "transparent"
                fillGradient: RadialGradient {
                    centerX: gem.width / 2
                    centerY: gem.height * (gem.isHovered ? 0.94 : 0.90)
                    centerRadius: gem.width * 0.38
                    focalX: gem.width / 2
                    focalY: gem.height * (gem.isHovered ? 0.96 : 0.92)
                    GradientStop { position: 0.0; color: Qt.alpha(Theme.mix(gem.baseBright, Theme.glowWhite, 0.74), gem.isHovered ? 0.56 : 0.48) }
                    GradientStop { position: 0.65; color: Qt.alpha(Theme.mix(gem.baseBright, Theme.glowWhite, 0.50), gem.isHovered ? 0.28 : 0.16) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
                PathAngleArc {
                    centerX: gem.width / 2

                    centerY: gem.height * (gem.isHovered ? 0.94 : 0.88)
                    radiusX: gem.width * 0.38
                    radiusY: gem.height * (gem.isHovered ? 0.06 : 0.16)
                    startAngle: 0
                    sweepAngle: 360
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 0.5
            radius: width / 2
            antialiasing: true
            color: "transparent"
            border.width: 1
            border.color: gem.isHovered
                ? Qt.alpha(Theme.glowWhite, 0.80)
                : (Theme.night ? Qt.alpha(Theme.mix(gem.baseBright, Theme.glowWhite, 0.52), 0.52) : Qt.alpha(Theme.glowWhite, 0.52))
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        antialiasing: true
        color: "transparent"
        border.width: 0.8
        border.color: Qt.alpha(Theme.shadowBlack, Theme.night ? 0.36 : 0.20)
    }

    IcoSession {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 0.9
        width: gem.iconSize
        height: gem.iconSize
        kindName: gem.kindName
        thickness: 2.05
        color: Qt.alpha(Theme.shadowBlack, 0.38)
    }
    IcoSession {
        anchors.centerIn: parent
        width: gem.iconSize
        height: gem.iconSize
        kindName: gem.kindName
        thickness: 2.05
        color: Theme.onOrb
    }
}
