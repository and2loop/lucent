// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: strip

    readonly property bool isActive: NiriState.onDesktop
    readonly property bool inCapsule: Theme.bar === "capsule"

    implicitWidth: 8
    width: 8
    Accessible.role: Accessible.Button
    Accessible.name: isActive ? I18n.t("desktop.return") : I18n.t("desktop.display")
    Accessible.onPressAction: NiriState.toggleDesktop()

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: strip.inCapsule ? 5 : 0
        anchors.bottomMargin: strip.inCapsule ? 5 : 0
        radius: strip.inCapsule ? 3 : 0
        color: area.pressed ? Theme.pressed : (area.containsMouse ? Theme.hoverSoft : "transparent")
        Behavior on color {
            enabled: !Theme.reduceMotion
            ColorAnimation { duration: 140 }
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -Theme.barTopMargin
        anchors.rightMargin: -Theme.barSideMargin
        anchors.leftMargin: strip.inCapsule ? -4 : 0
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            Sounds.playSound(strip.isActive ? "panel_close" : "panel_open")
            NiriState.toggleDesktop()
        }
    }
    Tooltip {
        goal: strip
        isHovered: area.containsMouse
        label: strip.isActive ? I18n.t("desktop.return") : I18n.t("desktop.display")
    }
}
