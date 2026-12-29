// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: ripple

    property bool isActive: false
    property color color: Theme.link
    property real phase: 0

    readonly property var rest: [0.35, 0.65, 0.5, 0.25]

    implicitWidth: 22
    implicitHeight: 18

    Timer {
        interval: 70
        repeat: true
        running: ripple.isActive
        onTriggered: ripple.phase = (ripple.phase + 0.34) % (Math.PI * 2)
    }

    Row {
        anchors.centerIn: parent
        spacing: 3
        Repeater {
            model: 4
            Rectangle {
                required property int index
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                radius: 1.5
                color: ripple.color
                height: 3 + (ripple.height - 3) * (ripple.isActive
                    ? 0.5 + 0.5 * Math.sin(ripple.phase * (index % 2 === 0 ? 1 : 2) + index * 1.7)
                    : ripple.rest[index])
            }
        }
    }
}
