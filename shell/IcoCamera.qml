// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.coral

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
            PathSvg { path: "M5 7 L8 7 L9.6 4.6 L14.4 4.6 L16 7 L19 7 A2 2 0 0 1 21 9 L21 17 A2 2 0 0 1 19 19 L5 19 A2 2 0 0 1 3 17 L3 9 A2 2 0 0 1 5 7 Z" }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            PathSvg { path: "M12 9.8 A3.2 3.2 0 1 1 12 16.2 A3.2 3.2 0 1 1 12 9.8 Z" }
        }
    }
}
