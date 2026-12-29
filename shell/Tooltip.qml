// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

PopupWindow {
    id: tooltip

    required property Item goal
    property string label: ""
    property bool isHovered: false

    onIsHoveredChanged: {
        if (!isHovered)
            wait.pass = false
    }
    readonly property bool isReady: isHovered && label !== "" && wait.pass
    visible: isReady
    color: "transparent"
    mask: Region {}
    implicitWidth: bodyText.width + 8
    implicitHeight: bodyText.height + 8
    anchor.item: goal
    anchor.rect.x: 0
    anchor.rect.y: goal.height + 4
    anchor.adjustment: PopupAdjustment.Slide

    Timer {
        id: wait
        property bool pass: false
        interval: 500
        running: tooltip.isHovered
        onTriggered: pass = true
    }

    BackgroundEffect.blurRegion: Region {
        item: Theme.blurZone(bodyText)
        radius: Theme.capsule(bodyText.height)
    }

    Glass {
        alpha: Theme.dockOpacity
        id: bodyText
        x: 4
        y: 4
        width: Math.min(360, labelText.implicitWidth + 20)
        height: labelText.implicitHeight + 12
        cornerRadius: Theme.capsule(height)
        elevation: 3
        revive: false
        hasShadow: false
        Text {
            id: labelText
            anchors.centerIn: parent
            width: Math.min(340, implicitWidth)
            text: tooltip.label
            color: Theme.text
            elide: Text.ElideRight
            textFormat: Text.PlainText
            font.family: Paths.fontName
            font.pixelSize: Theme.letter(12)
            font.weight: Font.DemiBold
        }
    }
}
