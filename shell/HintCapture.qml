// SPDX-License-Identifier: GPL-3.0-or-later

import Quickshell
import Quickshell.Wayland
import QtQuick

LazyLoader {
    active: ShellState.choosingWindow !== ""

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === ShellState.choosingWindow) || Quickshell.screens[0]
        anchors.top: true
        margins.top: Theme.bar === "edge" ? 23 : 24
        exclusionMode: ExclusionMode.Normal
        implicitWidth: bodyText.width + 16
        implicitHeight: bodyText.height + 16
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "quickshell-hint-capture"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
        BackgroundEffect.blurRegion: Region {
            item: Theme.blurZone(bodyText)
            radius: Theme.capsule(bodyText.height)
        }

        Glass {
            alpha: Theme.menuOpacity
            id: bodyText
            anchors.centerIn: parent
            width: noticeMsg.implicitWidth + 36
            height: 40
            cornerRadius: Theme.capsule(height)
            elevation: 3
            revive: false
            hasShadow: false
            Label {
                id: noticeMsg
                anchors.centerIn: parent
                text: I18n.t("cap.press_window")
            }
        }
    }
}
