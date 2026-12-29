// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: bp

    property string label: ""
    signal pressed

    implicitWidth: labelText.implicitWidth + 22
    implicitHeight: 28
    radius: height / 2
    color: "transparent"
    opacity: enabled ? 1 : 0.55

    activeFocusOnTab: true
    Keys.onReturnPressed: bp.pressed()
    Keys.onEnterPressed: bp.pressed()
    Keys.onSpacePressed: bp.pressed()
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.focusable: true
    Accessible.onPressAction: bp.pressed()
    scale: area.pressed && !Theme.reduceMotion ? 0.95 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap }
    }

    Relief {
        anchors.fill: parent
        radius: bp.radius
        base: Theme.secondaryGel
        isHovered: area.containsMouse || bp.activeFocus
        sunken: area.pressed
        flat: !bp.enabled
    }
    Label {
        id: labelText
        anchors.centerIn: parent
        anchors.verticalCenterOffset: area.pressed && !Theme.night ? 1 : 0
        text: bp.label
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: bp.pressed()
    }
    FocusRing {
        display: bp.activeFocus
        cornerRadius: bp.radius
    }
}
