// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "text"
    property color color: Theme.link

    implicitWidth: 14
    implicitHeight: 14
    Accessible.role: Accessible.Graphic
    Accessible.ignored: true

    readonly property var strokes: ({
        text: "M5 6 L19 6 M5 11 L19 11 M5 16 L14 16",
        link: "M10 14 a4 4 0 0 0 5.6 0 l3 -3 a4 4 0 0 0 -5.6 -5.6 l-1 1 M14 10 a4 4 0 0 0 -5.6 0 l-3 3 a4 4 0 0 0 5.6 5.6 l1 -1",
        code: "M8.5 7 L3.5 12 L8.5 17 M15.5 7 L20.5 12 L15.5 17",
        picture: "M6 4.5 L18 4.5 A3 3 0 0 1 21 7.5 L21 16.5 A3 3 0 0 1 18 19.5 L6 19.5 A3 3 0 0 1 3 16.5 L3 7.5 A3 3 0 0 1 6 4.5 Z "
            + "M10.6 10 A1.6 1.6 0 1 1 7.4 10 A1.6 1.6 0 1 1 10.6 10 Z M4 17 L9 12.5 L13 16 L16 13.5 L20 17",
        file: "M7 4 L14 4 L18 8 L18 20 L7 20 Z M14 4 L14 8 L18 8",
        color: "M20 12 A8 8 0 1 1 4 12 A8 8 0 1 1 20 12 Z",
        pinned: "M9 4 L15 4 L14 10 L17 13 L7 13 L10 10 Z M12 13 L12 20",
        whole: "M6 4 L9 4 A2 2 0 0 1 11 6 L11 9 A2 2 0 0 1 9 11 L6 11 A2 2 0 0 1 4 9 L4 6 A2 2 0 0 1 6 4 Z "
            + "M15 4 L18 4 A2 2 0 0 1 20 6 L20 9 A2 2 0 0 1 18 11 L15 11 A2 2 0 0 1 13 9 L13 6 A2 2 0 0 1 15 4 Z "
            + "M6 13 L9 13 A2 2 0 0 1 11 15 L11 18 A2 2 0 0 1 9 20 L6 20 A2 2 0 0 1 4 18 L4 15 A2 2 0 0 1 6 13 Z "
            + "M15 13 L18 13 A2 2 0 0 1 20 15 L20 18 A2 2 0 0 1 18 20 L15 20 A2 2 0 0 1 13 18 L13 15 A2 2 0 0 1 15 13 Z"
    })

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
            PathSvg {
                path: ico.strokes[ico.kindName] || ico.strokes.text
            }
        }
    }

    Shape {
        visible: ico.kindName === "color"
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: "transparent"
            fillColor: ico.color
            PathSvg {
                path: "M12 4 A8 8 0 0 1 12 20 Z"
            }
        }
    }
}
