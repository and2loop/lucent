// SPDX-License-Identifier: GPL-3.0-or-later


pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "shutdown"
    property color color: Theme.glowWhite

    readonly property var strokes: ({

        suspend: "M20.6 13.6 A8.6 8.6 0 1 1 10.4 3.4 A7.3 7.3 0 0 0 20.6 13.6 Z",

        restart: "M20.5 12 A8.5 8.5 0 1 1 18 6 L20.5 8.6 M20.5 3.6 L20.5 8.6 L15.5 8.6",

        shutdown: "M18 6 A8.5 8.5 0 1 1 6 6 M12 3 L12 11.5"
    })

    Accessible.ignored: true

    implicitWidth: 18
    implicitHeight: 18

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 1.85
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: ico.strokes[ico.kindName] || ""
            }
        }
    }
}
