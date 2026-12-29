// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "cloud"
    property color color: Theme.text
    readonly property var strokes: ({
        sun: "M16 12 A4 4 0 1 1 8 12 A4 4 0 1 1 16 12 M12 2.5 L12 4.6 M12 19.4 L12 21.5 M2.5 12 L4.6 12 M19.4 12 L21.5 12 M5.3 5.3 L6.8 6.8 M17.2 17.2 L18.7 18.7 M5.3 18.7 L6.8 17.2 M17.2 6.8 L18.7 5.3",
        moon: "M20.6 13.6 A8.6 8.6 0 1 1 10.4 3.4 A7.3 7.3 0 0 0 20.6 13.6 Z",
        partial: "M12 2 L12 4 M4.93 4.93 L6.34 6.34 M20 12 L22 12 M19.07 4.93 L17.66 6.34 M15.95 12.65 A4 4 0 0 0 10.02 8.52 M13 22 L7 22 A5 5 0 1 1 11.9 16 L13 16 A3 3 0 0 1 13 22 Z",
        partialNight: "M10.2 8.5 A6 6 0 0 1 16 4 A1 1 0 0 0 22 10 A6 6 0 0 1 19 15.2 M13 16 A3 3 0 1 1 13 22 L7 22 A5 5 0 1 1 11.9 16 Z",
        cloud: "M17.5 19 L9 19 A7 7 0 1 1 15.71 10 L17.5 10 A4.5 4.5 0 1 1 17.5 19 Z",
        rain: "M4 14.9 A7 7 0 1 1 15.71 8 L17.5 8 A4.5 4.5 0 0 1 20 16.24 M16 14 L16 20 M8 14 L8 20 M12 16 L12 22",
        storm: "M6 16.33 A7 7 0 1 1 15.71 8 L17.5 8 A4.5 4.5 0 0 1 18 16.97 M13 12 L10 17 L14 17 L11 22",
        snow: "M4 14.9 A7 7 0 1 1 15.71 8 L17.5 8 A4.5 4.5 0 0 1 20 16.24 M8 15 L8.01 15 M8 19 L8.01 19 M12 17 L12.01 17 M12 21 L12.01 21 M16 15 L16.01 15 M16 19 L16.01 19",
        mist: "M4 14.9 A7 7 0 1 1 15.71 8 L17.5 8 A4.5 4.5 0 0 1 20 16.24 M16 17 L7 17 M17 21 L9 21"
    })

    implicitWidth: 28
    implicitHeight: 28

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
