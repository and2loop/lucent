// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Rectangle {
    id: row

    property string label: ""
    property string meta: ""
    property bool dot: true
    property bool isOn: false
    property bool selected: false
    property bool clickable: true
    property int batteryInfo: -1
    property color metaColor: Theme.dimmed
    property color textColor: Theme.text

    readonly property bool highlighted: selected || (clickable && (area.containsMouse || activeFocus))

    readonly property color batteryColor: batteryInfo >= 0 && batteryInfo <= 10 ? Theme.coralText
        : (highlighted ? Theme.text : Theme.dimmed)
    default property alias trailing: rightGap.data
    signal pressed

    width: parent ? parent.width : 0
    implicitHeight: 32
    radius: Theme.capsule(height)
    color: selected ? Theme.accentSoft : (clickable && (area.containsMouse || activeFocus) ? Theme.hoverSoft : "transparent")
    activeFocusOnTab: clickable
    Keys.onReturnPressed: if (clickable) row.pressed()
    Keys.onEnterPressed: if (clickable) row.pressed()
    Keys.onSpacePressed: if (clickable) row.pressed()
    Accessible.role: clickable ? Accessible.Button : Accessible.StaticText
    Accessible.name: label
    Accessible.description: batteryInfo >= 0 ? I18n.t("row.battery", { n: batteryInfo }) + ". " + meta : meta
    Accessible.focusable: clickable
    Accessible.onPressAction: if (clickable) row.pressed()
    Behavior on color {
        enabled: !Theme.reduceMotion
        ColorAnimation { duration: Theme.durTone }
    }

    Rectangle {
        id: dotState
        visible: row.dot
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        width: 6
        height: 6
        radius: 3
        color: row.isOn ? Theme.toggleOn : "transparent"
        border.width: row.isOn ? 0 : 1.5
        border.color: Theme.dimmed
        opacity: row.isOn ? 1 : 0.45

        Rectangle {
            visible: row.isOn
            anchors.centerIn: parent
            width: 12
            height: 12
            radius: 6
            color: Theme.toggleOn
            opacity: 0.25
        }
    }
    Label {
        id: labelText
        x: row.dot ? 23 : 9
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(0, (rightGap.childrenRect.width > 0 ? rightGap.x
            : (stack.visible ? stack.x : metaLabel.x)) - x - 8)
        color: row.textColor
        text: row.label
    }
    Row {
        id: stack
        visible: row.batteryInfo >= 0
        anchors.right: metaLabel.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4
        IcoBattery {
            anchors.verticalCenter: parent.verticalCenter
            percent: row.batteryInfo
            color: row.batteryColor
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            kindName: "meta"
            font.pixelSize: Theme.letter(12)
            elide: Text.ElideNone
            color: row.batteryColor
            text: row.batteryInfo + " %"
        }
    }
    Label {
        id: metaLabel
        anchors.right: parent.right
        anchors.rightMargin: 9
        anchors.verticalCenter: parent.verticalCenter
        visible: rightGap.childrenRect.width === 0
        kindName: "meta"
        color: row.highlighted ? Theme.text : row.metaColor
        text: row.meta
        elide: Text.ElideNone
    }
    Item {
        id: rightGap
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: childrenRect.width
        height: childrenRect.height
    }

    MouseArea {
        id: area
        anchors.fill: parent
        z: -1
        enabled: row.clickable
        hoverEnabled: true
        cursorShape: row.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: row.pressed()
    }
    FocusRing {
        display: row.activeFocus
        cornerRadius: row.radius
        slack: 0
    }
}
