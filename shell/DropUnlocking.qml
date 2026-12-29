// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    required property var modelData
    required property var ctx
    readonly property var photo: ctx.photos[modelData.name] || null
    readonly property bool simple: Theme.reduceMotion || Theme.noShaders
    property real advance: 0

    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "lucent-drop"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    mask: Region {}

    NumberAnimation on advance {
        running: win.ctx.released
        from: 0
        to: 1
        duration: win.simple ? Theme.durMedium : Theme.durScene
    }

    property bool painted: false
    Connections {
        target: canvas.Window.window
        enabled: !win.painted
        function onFrameSwapped() {
            win.painted = true
            win.ctx.dropPainted(win.modelData.name)
        }
    }

    Item {
        id: canvas
        anchors.fill: parent
        opacity: win.simple ? 1 - win.advance : 1

        WallpaperSteam {
            id: steam
            anchors.fill: parent
            animated: false
        }
        ShaderEffectSource {
            id: texture
            sourceItem: win.simple ? null : steam
            hideSource: true
            visible: false
        }
        ShaderEffect {
            anchors.fill: parent
            visible: !win.simple
            property var wallpaper: texture
            property real progress: win.advance
            property real night: Theme.night ? 1 : 0
            property size sizePx: Qt.size(width, height)
            property point origin: win.photo ? Qt.point(win.photo.x, win.photo.y) : Qt.point(width / 2, height / 2)
            property point field: win.photo ? Qt.point(win.photo.boxWidth / 2, win.photo.boxHeight / 2) : Qt.point(140, 19)
            fragmentShader: "shaders/drop.frag.qsb"
        }
        Image {
            anchors.fill: parent
            source: win.photo ? win.photo.url : ""
            opacity: win.simple ? 1 : 1 - Math.min(1, win.advance / 0.18)
        }
    }
}
