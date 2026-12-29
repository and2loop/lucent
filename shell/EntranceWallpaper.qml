// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "quickshell-entry"
    mask: Region {}

    Image {
        id: picture
        anchors.fill: parent
        source: "file://" + (Theme.night ? Theme.nightPicture : Theme.dayPicture)
        fillMode: Image.PreserveAspectCrop
        smooth: true
        opacity: 0
    }
    SequentialAnimation {
        running: picture.status === Image.Ready
        PauseAnimation { duration: Entrance.breather }
        NumberAnimation { target: picture; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
    }
}
