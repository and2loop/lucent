// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

Item {
    id: icon

    property string source: ""
    property string label: ""

    Image {
        id: picture
        anchors.fill: parent
        sourceSize: Qt.size(80, 80)
        source: icon.source
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
    }
    Rectangle {
        anchors.fill: parent
        anchors.margins: Math.round(parent.width * 0.04)
        radius: width * 0.28
        visible: icon.source === "" || picture.status === Image.Error
        color: Theme.link
        Text {
            anchors.centerIn: parent
            text: icon.label.charAt(0).toUpperCase()
            color: Theme.initialDock
            font.family: Paths.fontName
            font.pixelSize: Math.round(parent.width * 0.52)
            font.bold: true
        }
    }
}
