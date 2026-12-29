// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.text
    property bool dot: false
    property color dotColor: Theme.coral

    implicitWidth: 16
    implicitHeight: 16
    Accessible.role: Accessible.Graphic
    Accessible.ignored: true

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: Qt.alpha(ico.color, 0.10)
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M5 4 L19 4 A2 2 0 0 1 21 6 L21 14 A2 2 0 0 1 19 16 L5 16 A2 2 0 0 1 3 14 L3 6 A2 2 0 0 1 5 4 Z" }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: "M9 20 L15 20 M12 16 L12 20" }
        }

        ShapePath {
            strokeColor: "transparent"
            strokeWidth: 0
            fillColor: ico.dot ? ico.dotColor : "transparent"
            PathSvg { path: "M12 7.2 A2.8 2.8 0 1 1 12 12.8 A2.8 2.8 0 1 1 12 7.2 Z" }
        }
    }
}
