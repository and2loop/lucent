// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Shapes

Item {
    id: ico

    property int percent: 80
    property bool charging: false
    property bool pluggedIn: false
    property bool lidMode: false
    property color color: Theme.text
    readonly property color fill: charging ? Theme.toggleOn : Theme.stackColor(percent, Theme.toggleOn)

    implicitWidth: lidMode ? 33 : 22
    implicitHeight: 16

    Item {
        id: stack
        width: 22
        height: 16
        readonly property real k: 22 / 26

        Rectangle {
            x: 1.5 * stack.k
            y: 3 * stack.k + 0.5
            width: 19 * stack.k
            height: 10 * stack.k + 1
            radius: 2.6 * stack.k
            color: "transparent"
            border.width: 1.4
            border.color: ico.color
            antialiasing: true
        }
        Rectangle {
            x: 21.5 * stack.k
            y: 6 * stack.k + 0.5
            width: 2.2 * stack.k
            height: 4 * stack.k + 1
            radius: 1
            color: ico.color
            opacity: 0.75
            antialiasing: true
        }

        Rectangle {
            x: 3.5 * stack.k
            y: 5 * stack.k + 0.5
            width: Math.max(1.5, Math.round(Math.max(0, ico.percent) / 100 * 14 * 10) / 10) * stack.k
            height: 6 * stack.k + 1
            radius: 1.2
            color: ico.fill
            antialiasing: true
        }

        Shape {
            visible: ico.pluggedIn
            width: 26
            height: 16
            scale: stack.k
            transformOrigin: Item.TopLeft
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: Theme.strokeBolt
                strokeWidth: 0.6
                joinStyle: ShapePath.RoundJoin
                fillColor: Theme.glowWhite
                PathSvg { path: "M12.4 3.6 L8.6 8.6 L11.3 8.6 L10.4 12.6 L14.2 7.5 L11.5 7.5 L12.4 3.6 Z" }
            }
        }
    }

    Shape {
        visible: ico.lidMode
        x: 24
        y: 4
        width: 9
        height: 9
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Theme.indicator
            strokeWidth: 1.4
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M1.5 2.5 L7.5 2.5 L7.5 6 L1.5 6 Z M0.5 8 L8.5 8" }
        }
    }
}
