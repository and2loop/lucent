// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "zone"
    property color color: Theme.text

    Accessible.ignored: true

    readonly property var strokes: ({
        zone: "M4 8 L4 4 L8 4 M16 4 L20 4 L20 8 M20 16 L20 20 L16 20 M8 20 L4 20 L4 16 M11 4 L13 4 M11 20 L13 20 M4 11 L4 13 M20 11 L20 13",
        window: "M5 5 L19 5 Q21 5 21 7 L21 17 Q21 19 19 19 L5 19 Q3 19 3 17 L3 7 Q3 5 5 5 Z M3 9.5 L21 9.5",
        screen: "M5 4 L19 4 Q21 4 21 6 L21 14 Q21 16 19 16 L5 16 Q3 16 3 14 L3 6 Q3 4 5 4 Z M12 16 L12 20 M8 20 L16 20",
        text: "M4 7 L4 4 L7 4 M17 4 L20 4 L20 7 M20 17 L20 20 L17 20 M7 20 L4 20 L4 17 M8 9 L16 9 M12 9 L12 16",
        record: "M3 12 A9 9 0 1 0 21 12 A9 9 0 1 0 3 12 Z",
        stop: "M3 12 A9 9 0 1 0 21 12 A9 9 0 1 0 3 12 Z"
    })

    implicitWidth: 24
    implicitHeight: 24

    Shape {
        width: 24
        height: 24
        scale: ico.width / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: ico.color
            strokeWidth: 1.8
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: ico.strokes[ico.kindName] || "" }
        }
    }

    Rectangle {
        visible: ico.kindName === "record" || ico.kindName === "stop"
        anchors.centerIn: parent
        width: ico.width * (ico.kindName === "stop" ? 0.33 : 0.4)
        height: width
        radius: ico.kindName === "stop" ? 1.5 : width / 2
        color: ico.color
    }
}
