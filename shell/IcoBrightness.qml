// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.text

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        x: 0.5
        y: 0.5
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: Qt.alpha(ico.color, 0.20)
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 4.2; radiusY: 4.2; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg {
                path: "M12 2.2 L12 4.4 M12 19.6 L12 21.8 M5.1 5.1 L6.6 6.6 M17.4 17.4 L18.9 18.9 M2.2 12 L4.4 12 M19.6 12 L21.8 12 M5.1 18.9 L6.6 17.4 M17.4 6.6 L18.9 5.1"
            }
        }
    }
}
