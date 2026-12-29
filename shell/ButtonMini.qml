// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: button

    property string glyph: "close"
    property string tip: ""
    property bool danger: false
    signal pressed

    implicitWidth: 24
    implicitHeight: 24
    radius: 8
    color: area.pressed ? Theme.pressed : (area.containsMouse || activeFocus ? (danger ? Qt.alpha(Theme.coral, 0.22) : Theme.hoverSoft) : "transparent")
    activeFocusOnTab: true
    Keys.onReturnPressed: button.pressed()
    Keys.onEnterPressed: button.pressed()
    Keys.onSpacePressed: button.pressed()
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.focusable: true
    Accessible.onPressAction: button.pressed()
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: 120 }
    }

    IcoGlyph {
        anchors.centerIn: parent
        width: 12
        height: 12
        kindName: button.glyph
        thickness: 2.4
        color: button.danger && (area.containsMouse || button.activeFocus) ? Theme.coralText : Theme.text
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        onClicked: button.pressed()
    }
    FocusRing {
        display: button.activeFocus
        cornerRadius: button.radius
    }
    Tooltip {
        goal: button
        isHovered: area.containsMouse && button.tip !== ""
        label: button.tip
    }
}
