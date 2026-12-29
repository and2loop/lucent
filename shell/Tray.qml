// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: button

    required property string screenName
    readonly property bool isActive: ShellState.trayOpen && ShellState.trayScreen === screenName

    function pushDown() {
        var center = button.mapToItem(null, button.width / 2, 0).x
        ShellState.pressTray(button.screenName, center)
    }

    Component.onCompleted: ShellState.annotateButton("tray", screenName, button)

    implicitWidth: 28
    implicitHeight: 26
    radius: height / 2
    color: area.pressed ? Theme.pressed : (isActive ? Theme.accentSoft : (area.containsMouse ? Theme.hover : "transparent"))
    border.width: isActive ? 1 : 0
    border.color: Theme.indicator
    scale: area.pressed && !Theme.reduceMotion ? 0.93 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
    }
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    Accessible.role: Accessible.Button
    Accessible.name: I18n.t("tray.title")
    Accessible.description: (ItemsTray.attention ? I18n.t("tray.attention") : "")
        + (isActive ? I18n.t("tray.open") : I18n.t("tray.sample"))
    Accessible.onPressAction: button.pushDown()

    IcoGlyph {
        anchors.centerIn: parent
        kindName: "chevronUp"
        width: 12
        height: 12
        thickness: 2.2
        color: Theme.text
        rotation: button.isActive ? 180 : 0
        Behavior on rotation {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
    }

    Rectangle {
        visible: ItemsTray.attention
        width: 6
        height: 6
        radius: 3
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 4
        anchors.topMargin: 3
        color: Theme.coral
    }

    MouseArea {
        id: area
        anchors.fill: parent
        anchors.topMargin: -(Theme.barTopMargin + 4)
        anchors.bottomMargin: -4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        onClicked: button.pushDown()
    }
    Tooltip {
        goal: button
        isHovered: area.containsMouse && !ShellState.trayOpen && !ShellState.panelOpen
        label: I18n.t("tray.title")
    }
}
