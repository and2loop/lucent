// SPDX-License-Identifier: GPL-3.0-or-later
// Base of every panel: a full-screen layer that closes on Escape or on a click
// outside, with the shared opening and closing animation.

import QtQuick
import Quickshell
import Quickshell.Wayland

PanelWindow {
    id: win

    required property string keyName
    required property string spaceNames
    property real blurRadius: Theme.menuRadius
    property int modeExclusion: ExclusionMode.Normal
    property bool handleEscape: true
    property Item blurTarget: null
    property bool fastKeyboard: false
    property var curveLinear: null

    property Item originButton: null
    property real originX: -1
    property real originWidth: 0
    property bool fromDown: false

    readonly property bool isOpen: ShellState.thisOpen(keyName)
    readonly property bool motion: !Theme.reduceMotion
    property real appearance: 0
    readonly property bool reallyVisible: appearance > 0.25
    readonly property alias focusRoot: rootFocus

    readonly property real popupEntrance: !motion ? 1 : Math.max(0, Math.min(1, appearance))
    readonly property real popupOpacity: !motion ? (isOpen ? 1 : 0) : Math.min(1, Math.max(0, appearance) * 1.45)

    Binding {
        target: win.blurTarget
        property: "shadowAlpha"
        value: Math.max(0, Math.min(1, win.appearance))
        when: win.blurTarget !== null
    }
    default property alias content: rootFocus.data

    readonly property real occupiesRight: {
        var c = blurTarget
        if (!c || !(isOpen || appearance > 0))
            return 0
        if (c.x + c.width <= width - 328 || c.x < 336 || c.y >= height / 2)
            return 0
        return Math.round(width - c.x)
    }
    onOccupiesRightChanged: ShellState.reserveRight(keyName, screen ? screen.name : "", occupiesRight)
    Component.onDestruction: ShellState.reserveRight(keyName, "", 0)

    signal aboutToOpen()
    signal aboutToClose()
    signal dismissed()

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: win.modeExclusion
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: spaceNames
    WlrLayershell.keyboardFocus: isOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Item {
        id: shapeBlur
        readonly property Item obj: win.blurTarget
        x: obj ? obj.x : 0
        y: obj ? obj.y : 0
        width: obj ? obj.width : 0
        height: obj ? obj.height : 0
    }

    BackgroundEffect.blurRegion: Region {
        item: win.reallyVisible && win.blurTarget !== null && shapeBlur.height > 1
            ? Theme.blurZone(shapeBlur) : null
        radius: win.blurRadius
    }
    mask: Region {
        item: win.isOpen ? capture : null
    }

    Component.onCompleted: {
        aboutToOpen()
        openAnim.start()
    }

    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            aboutToOpen()
            openAnim.start()
        } else {
            aboutToClose()
            openAnim.stop()
            closeAnim.start()
        }
    }

    NumberAnimation {
        id: openAnim
        target: win
        property: "appearance"
        to: 1
        duration: !win.motion ? 0 : (win.fastKeyboard ? Theme.keyboardOpenDuration : Theme.durMedium)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: !win.fastKeyboard && win.curveLinear ? win.curveLinear : Theme.curveExit
    }
    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: win
            property: "appearance"
            to: 0
            duration: !win.motion ? 0 : (win.fastKeyboard ? Theme.keyboardCloseDuration : Theme.durShort)
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
        ScriptAction {
            script: {

                if (win.motion)
                    win.endIfClosed()
                else
                    Qt.callLater(win.endIfClosed)
            }
        }
    }
    function endIfClosed() {
        if (!win.isOpen)
            ShellState.endClosing(win.keyName)
    }

    MouseArea {
        id: capture
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: {
            win.dismissed()
            ShellState.closePopup(win.keyName)
        }
    }

    FocusScope {
        id: rootFocus
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: event => {
            if (win.handleEscape) {
                ShellState.closePopup(win.keyName)
                event.accepted = true
            } else {
                event.accepted = false
            }
        }
    }
}
