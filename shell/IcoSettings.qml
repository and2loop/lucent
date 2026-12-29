// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property color color: Theme.text

    Accessible.role: Accessible.Graphic
    Accessible.name: I18n.t("cc.settings")

    implicitWidth: 16
    implicitHeight: 16

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 3.4
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            PathSvg {
                path: "M12 5.6 L12 2.2 M12 18.4 L12 21.8 M18.4 12 L21.8 12 M5.6 12 L2.2 12 M16.5 7.5 L18.9 5.1 M16.5 16.5 L18.9 18.9 M7.5 16.5 L5.1 18.9 M7.5 7.5 L5.1 5.1"
            }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: Qt.alpha(ico.color, 0.14)
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 6.6; radiusY: 6.6; startAngle: 0; sweepAngle: 360 }
        }

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 2
            fillColor: "transparent"
            PathAngleArc { centerX: 12; centerY: 12; radiusX: 2.6; radiusY: 2.6; startAngle: 0; sweepAngle: 360 }
        }
    }
}
