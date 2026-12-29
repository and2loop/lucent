// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property int level: 3
    property bool dimmed: false
    property bool bluetooth: false
    property color color: Theme.text
    readonly property real faint: 0.22

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: !ico.dimmed && ico.level > 0

        ShapePath {
            strokeColor: Qt.alpha(ico.color, ico.level >= 3 ? 1 : ico.faint)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M2.5 9 A15 15 0 0 1 21.5 9" }
        }
        ShapePath {
            strokeColor: Qt.alpha(ico.color, ico.level >= 2 ? 1 : ico.faint)
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M5.8 12.8 A10 10 0 0 1 18.2 12.8" }
        }
        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M9 16.4 A5 5 0 0 1 15 16.4" }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: ico.color
            PathSvg { path: "M10.7 20 A1.3 1.3 0 1 0 13.3 20 A1.3 1.3 0 1 0 10.7 20 Z" }
        }
    }

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        visible: ico.dimmed || ico.level <= 0
        opacity: 0.6

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M2.5 9 A15 15 0 0 1 21.5 9 M8.5 16.5 A5 5 0 0 1 15.5 16.5 M3 3 L21 21" }
        }
        ShapePath {
            strokeColor: "transparent"
            fillColor: ico.color
            PathSvg { path: "M10.8 20 A1.2 1.2 0 1 0 13.2 20 A1.2 1.2 0 1 0 10.8 20 Z" }
        }
    }

    Rectangle {
        visible: ico.bluetooth
        width: 5
        height: 5
        radius: 2.5
        x: ico.width - 2
        y: ico.height - 5
        color: Theme.indicator
        border.width: 1
        border.color: Theme.clipIcon
    }
}
