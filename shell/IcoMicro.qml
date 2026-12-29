// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property bool muted: false
    property color color: Theme.coral

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer
        opacity: ico.muted ? 0.65 : 1

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: Qt.alpha(ico.color, 0.22)
            PathSvg { path: "M9 5 A3 3 0 0 1 15 5 L15 11 A3 3 0 0 1 9 11 Z" }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M6 11 A6 6 0 0 0 18 11 M12 17 L12 21 M9 21 L15 21" }
        }
    }

    Shape {
        visible: ico.muted
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2.2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M4 4 L20 20" }
        }
    }
}
