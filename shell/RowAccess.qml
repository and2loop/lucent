// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: row

    property string label: ""
    property string comboCaps: ""
    default property alias iconName: iconGap.data

    readonly property real neededWidth: 10 + 16 + 8 + labelText.implicitWidth + 12 + combo.implicitWidth + 10
    signal enable

    width: parent ? parent.width : 0
    height: 32
    radius: Theme.capsule(height)
    color: area.pressed ? Theme.pressed : (area.containsMouse || activeFocus ? Theme.hoverSoft : "transparent")
    activeFocusOnTab: true
    Keys.onReturnPressed: row.enable()
    Keys.onEnterPressed: row.enable()
    Keys.onSpacePressed: row.enable()
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: comboCaps !== "" ? I18n.t("dock.shortcut", { combo: comboCaps }) : ""
    Accessible.focusable: true
    Accessible.onPressAction: row.enable()
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: 140 }
    }

    Row {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        Item {
            id: iconGap
            width: 16
            height: 16
            anchors.verticalCenter: parent.verticalCenter
        }
        Label {
            id: labelText
            anchors.verticalCenter: parent.verticalCenter
            text: row.label
        }
    }
    Label {
        id: combo
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        kindName: "meta"
        font.pixelSize: Theme.letter(12)
        text: row.comboCaps
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Sounds.playSound("hover")
        onClicked: row.enable()
    }
    FocusRing {
        display: row.activeFocus
        cornerRadius: row.radius
        slack: 0
    }
}
