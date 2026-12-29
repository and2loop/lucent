// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: button

    property string kindName: ""
    property string label: ""
    property color ink: Theme.text
    property color wallpaper: Theme.tilePane
    property color wallpaperHovered: Theme.tilePaneHovered
    property color edgeLine: Theme.tileBorder
    default property alias content: canvas.data
    signal pressed

    implicitWidth: 28
    implicitHeight: 28
    radius: height / 2
    color: area.containsMouse || activeFocus ? wallpaperHovered : wallpaper
    border.width: 1
    border.color: edgeLine
    activeFocusOnTab: true
    Keys.onReturnPressed: button.pressed()
    Keys.onEnterPressed: button.pressed()
    Keys.onSpacePressed: button.pressed()
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: button.pressed()
    scale: area.pressed && !Theme.reduceMotion ? 0.94 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    IcoGlyph {
        anchors.centerIn: parent
        visible: button.kindName !== ""
        width: 14
        height: 14
        kindName: button.kindName
        color: button.ink
    }
    Item {
        id: canvas
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: button.pressed()
    }
    Tooltip {
        goal: button
        isHovered: area.containsMouse
        label: button.label
    }
    FocusRing {
        display: button.activeFocus
        cornerRadius: button.radius
    }
}
