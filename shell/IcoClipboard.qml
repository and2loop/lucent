// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.link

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
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg { path: "M8 5 L6 5 A2 2 0 0 0 4 7 L4 19 A2 2 0 0 0 6 21 L18 21 A2 2 0 0 0 20 19 L20 7 A2 2 0 0 0 18 5 L16 5 M9 3 L15 3 A1 1 0 0 1 16 4 L16 6 A1 1 0 0 1 15 7 L9 7 A1 1 0 0 1 8 6 L8 4 A1 1 0 0 1 9 3 Z" }

            PathSvg { path: "M8 12 L16 12 M8 16 L13 16" }
        }
    }
}
