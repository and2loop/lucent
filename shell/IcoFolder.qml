// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.text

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
            fillColor: Qt.alpha(ico.color, 0.14)
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M3 7 A2 2 0 0 1 5 5 L9 5 L11.5 7.5 L19 7.5 A2 2 0 0 1 21 9.5 L21 17 A2 2 0 0 1 19 19 L5 19 A2 2 0 0 1 3 17 Z" }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M8.5 13.2 L15 13.2 M12.4 10.6 L15 13.2 L12.4 15.8" }
        }
    }
}
