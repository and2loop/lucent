// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell.Widgets

Item {
    id: op

    property string label: ""
    property color tone: Theme.aeroBlue
    property string picture: ""
    // A picture inside the orb instead of its plain tone.
    property string skin: ""
    property bool selected: false
    signal pressed

    readonly property real grow: Math.max(1, Theme.textScale)
    implicitWidth: Math.round((picture === "" ? 76 : 104) * grow)
    implicitHeight: Math.round((picture === "" ? 62 : 82) * grow)
    activeFocusOnTab: true
    Keys.onReturnPressed: op.pressed()
    Keys.onEnterPressed: op.pressed()
    Keys.onSpacePressed: op.pressed()
    Accessible.role: Accessible.RadioButton
    Accessible.name: label
    Accessible.checked: selected
    Accessible.focusable: true
    Accessible.onPressAction: op.pressed()
    scale: area.pressed && !Theme.reduceMotion ? 0.95 : 1
    Behavior on scale {
        enabled: !Theme.reduceMotion
        NumberAnimation { duration: Theme.durTap }
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: area.containsMouse ? Theme.hoverSoft : "transparent"
        border.width: op.selected ? 1 : 0
        border.color: Theme.glassEdge
    }
    Rectangle {
        visible: op.picture === ""
        anchors.horizontalCenter: parent.horizontalCenter
        y: 7
        width: 30
        height: 30
        radius: 15
        border.width: 1
        border.color: Theme.glassEdge
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.mix(op.tone, Theme.glowWhite, 0.55) }
            GradientStop { position: 0.55; color: op.tone }
            GradientStop { position: 1.0; color: Theme.mix(op.tone, Theme.glowWhite, 0.30) }
        }
        ClippingRectangle {
            visible: op.skin !== ""
            anchors.fill: parent
            anchors.margins: 1
            radius: width / 2
            color: "transparent"
            Image {
                anchors.fill: parent
                source: op.skin === "" ? "" : "file://" + op.skin
                sourceSize: Qt.size(96, 60)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
        Rectangle {
            x: 8
            y: 3
            width: 14
            height: 7
            radius: 3.5
            color: Theme.knobShine
        }
    }
    Rectangle {
        visible: op.picture !== ""
        x: 6
        y: 6
        width: parent.width - 12
        height: 54
        radius: 9
        color: Theme.tooltip
        border.width: 1
        border.color: Theme.glassEdge
        ClippingRectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: 8
            color: "transparent"
            Image {
                anchors.fill: parent
                source: op.picture === "" ? "" : "file://" + op.picture
                sourceSize: Qt.size(184, 108)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }
    Label {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 4
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(implicitWidth, parent.width - 6)
        kindName: "meta"
        color: Theme.text
        text: op.label
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: op.pressed()
    }
    FocusRing {
        display: op.activeFocus
        cornerRadius: 12
    }
}
