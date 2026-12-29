// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "chevronRight"
    property color color: Theme.text
    property real thickness: 2.2

    Accessible.role: Accessible.Graphic
    Accessible.ignored: true

    readonly property var strokes: ({
        close: "M6 6 L18 18 M18 6 L6 18",
        minimize: "M6 12 L18 12",
        minimizeBar: "M4.5 12 L19.5 12",
        closeBar: "M5.5 5.5 L18.5 18.5 M18.5 5.5 L5.5 18.5",
        arrowRight: "M4.5 12 L19.5 12 M13.5 6 L19.5 12 L13.5 18",
        chevronLeft: "M15 5 L8.5 12 L15 19",
        chevronRight: "M9 5 L15.5 12 L9 19",
        chevronDown: "M5 9 L12 15.5 L19 9",
        chevronUp: "M5 15 L12 8.5 L19 15",
        check: "M5 12.5 L10 17.5 L19 7",
        pin: "M9 4 L15 4 L14.2 10 L17 13.5 L7 13.5 L9.8 10 Z M12 13.5 L12 20",
        mic: "M9 6 A3 3 0 0 1 15 6 L15 11 A3 3 0 0 1 9 11 Z M5.5 11.5 A6.5 6.5 0 0 0 18.5 11.5 M12 18 L12 21",
        sun: "M12 8 A4 4 0 1 1 11.99 8 M12 2.5 L12 4.5 M12 19.5 L12 21.5 M2.5 12 L4.5 12 M19.5 12 L21.5 12 M5.3 5.3 L6.7 6.7 M17.3 17.3 L18.7 18.7 M18.7 5.3 L17.3 6.7 M6.7 17.3 L5.3 18.7",
        moon: "M20 14.5 A8.5 8.5 0 0 1 9.5 4 A8.5 8.5 0 1 0 20 14.5 Z",
        wifi: "M2.5 9 A15 15 0 0 1 21.5 9 M5.8 12.8 A10 10 0 0 1 18.2 12.8 M9 16.4 A5 5 0 0 1 15 16.4 M12 20 L12.01 20",
        bluetooth: "M7 7.5 L17 16.5 L12 21 L12 3 L17 7.5 L7 16.5",
        doNotDisturb: "M6.5 17 L6.5 11 A5.5 5.5 0 0 1 17.5 11 L17.5 17 M4.5 17 L19.5 17 M12 3 L12 5.5 M10 20 A2 2 0 0 0 14 20 M3.5 3.5 L20.5 20.5",
        awake: "M5 9 L17 9 L17 14 A5 5 0 0 1 12 19 L10 19 A5 5 0 0 1 5 14 Z M17 10.5 L18.5 10.5 A2.5 2.5 0 0 1 18.5 15.5 L16.5 15.5 M9 3 L9 6 M13 3 L13 6",
        saving: "M5 19 C5 10 10 5 19 5 C19 14 14 19 7 19 M5 19 C7 14 10 11 14 10",
        balancedMode: "M12 5 L12 19 M7 19 L17 19 M5 8 L19 8 M5 8 L2.5 14 L7.5 14 Z M19 8 L16.5 14 L21.5 14 Z",
        performance: "M13 3 L5 14 L11 14 L10 21 L18 10 L12 10 Z",
        screen: "M3 5 L21 5 L21 16 L3 16 Z M9 20 L15 20 M12 16 L12 20",
        speaker: "M4 9.5 L7.5 9.5 L12 5.5 L12 18.5 L7.5 14.5 L4 14.5 Z M16 9 A4.5 4.5 0 0 1 16 15 M18.5 6.5 A8 8 0 0 1 18.5 17.5",
        battery: "M3 8 L18 8 L18 16 L3 16 Z M21 11 L21 13 M6.5 11 L6.5 13 M10 11 L10 13",
        clipboard: "M8 4.5 L6 4.5 L6 21 L18 21 L18 4.5 L16 4.5 M9 3 L15 3 L15 6 L9 6 Z M9 11 L15 11 M9 15 L15 15",
        apps: "M4 4 L10 4 L10 10 L4 10 Z M14 4 L20 4 L20 10 L14 10 Z M4 14 L10 14 L10 20 L4 20 Z M14 14 L20 14 L20 20 L14 20 Z",
        info: "M12 3 A9 9 0 1 1 11.99 3 M12 11 L12 17 M12 7.5 L12.01 7.5",
        keyboard: "M2.5 6.5 L21.5 6.5 L21.5 17.5 L2.5 17.5 Z M6 10 L6.01 10 M10 10 L10.01 10 M14 10 L14.01 10 M18 10 L18.01 10 M7 14 L17 14"
    })

    implicitWidth: 12
    implicitHeight: 12

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: ico.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: ico.strokes[ico.kindName] || ""
            }
        }
    }
}
