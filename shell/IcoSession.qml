// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property string kindName: "shutdown"
    property color color: Theme.text
    property real thickness: 1.85

    readonly property var names: ({ lock: I18n.t("session.lock"), quit: I18n.t("session.log_out"), suspend: I18n.t("session.suspend"), restart: I18n.t("session.restart"), shutdown: I18n.t("session.shut_down") })
    Accessible.role: Accessible.Graphic
    Accessible.name: names[kindName] || ""
    readonly property var strokes: ({

        lock: "M7 10.5 L17 10.5 A3 3 0 0 1 20 13.5 L20 18 A3 3 0 0 1 17 21 L7 21 A3 3 0 0 1 4 18 L4 13.5 A3 3 0 0 1 7 10.5 Z M7.5 10.5 L7.5 7.5 A4.5 4.5 0 0 1 16.5 7.5 L16.5 10.5 M12 15 L12 16.6",

        quit: "M10 4 L7 4 A3 3 0 0 0 4 7 L4 17 A3 3 0 0 0 7 20 L10 20 M10 12 L20 12 M16.2 8.2 L20 12 L16.2 15.8",

        suspend: "M20.6 13.6 A8.6 8.6 0 1 1 10.4 3.4 A7.3 7.3 0 0 0 20.6 13.6 Z",

        restart: "M20.5 12 A8.5 8.5 0 1 1 18 6 L20.5 8.6 M20.5 3.6 L20.5 8.6 L15.5 8.6",

        shutdown: "M18 6 A8.5 8.5 0 1 1 6 6 M12 3 L12 11.5"
    })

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
