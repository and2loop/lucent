// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property bool night: Theme.night
    property bool nightLight: false
    property color color: Theme.text

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        visible: !ico.night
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
            fillColor: "transparent"
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 9; radiusY: 9; startAngle: 0; sweepAngle: 360 }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            joinStyle: ShapePath.RoundJoin
            fillColor: ico.color
            PathSvg { path: "M12 3 A9 9 0 0 1 12 21 Z" }
        }
    }
    Shape {
        visible: ico.night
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
            fillColor: "transparent"
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 9; radiusY: 9; startAngle: 0; sweepAngle: 360 }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            joinStyle: ShapePath.RoundJoin
            fillColor: ico.color
            PathSvg { path: "M12 3 A9 9 0 0 0 12 21 Z" }
        }
    }

    Rectangle {
        visible: ico.nightLight
        width: 5
        height: 5
        radius: 2.5
        x: ico.width - 1
        y: -2
        color: Theme.amber
    }
}
