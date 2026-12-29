// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property int volume: 50
    property bool mute: false
    property color color: Theme.text
    readonly property bool noSound: mute || volume <= 0
    readonly property real faint: 0.18

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        opacity: ico.noSound ? 0.75 : 1

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            joinStyle: ShapePath.RoundJoin
            fillColor: Qt.alpha(ico.color, 0.18)
            PathSvg { path: "M10 5 L5.5 9 L2 9 L2 15 L5.5 15 L10 19 Z" }
        }
    }

    Shape {
        visible: !ico.noSound
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M13.5 9.5 A3.8 3.8 0 0 1 13.5 14.5" }
        }
        ShapePath {
            strokeColor: Qt.alpha(ico.color, ico.volume >= 35 ? 1 : ico.faint)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M16.5 7 A7.2 7.2 0 0 1 16.5 17" }
        }
        ShapePath {
            strokeColor: Qt.alpha(ico.color, ico.volume >= 70 ? 1 : ico.faint)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M19.5 4.5 A10.6 10.6 0 0 1 19.5 19.5" }
        }
    }

    Shape {
        visible: ico.noSound
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        opacity: 0.75

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M16 9 L22 15 M22 9 L16 15" }
        }
    }
}
