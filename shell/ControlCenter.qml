// SPDX-License-Identifier: GPL-3.0-or-later
// Quick controls: network, Bluetooth, sound, brightness and power profile.

import QtQuick

Popup {
    id: win

    keyName: "panel"
    spaceNames: "quickshell-panel"
    blurRadius: Theme.panelRadius
    blurTarget: glass
    originButton: ShellState.barButton("panel", ShellState.screenName)

    readonly property int boxWidth: 338
    readonly property int marginRight: 8
    readonly property int topGap: 8

    function moveFocus(forward) {
        var current = root.Window.activeFocusItem
        var fromValue = current && current !== root ? current : root
        var next = fromValue.nextItemInFocusChain(forward)
        if (next)
            next.forceActiveFocus()
    }
    Connections {
        target: ShellState
        function onSubviewChanged() {
            root.forceActiveFocus()
            Qt.callLater(function () {
                var a = root.Window.activeFocusItem
                if (!a || !a.visible)
                    root.forceActiveFocus()
            })
        }
    }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onUpPressed: win.moveFocus(false)
        Keys.onDownPressed: win.moveFocus(true)

        Glass {
            id: glass
            elevation: 3
            cornerRadius: Theme.panelRadius
            width: win.boxWidth
            x: win.width - width - win.marginRight
            y: win.topGap - (1 - win.popupEntrance) * Theme.shiftPopup
            opacity: win.popupOpacity

            transformOrigin: Item.TopRight
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
            height: zone.height + 24
            Behavior on height {
                enabled: win.motion && win.appearance >= 1
                NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.forceActiveFocus()
            }

            Flickable {
                id: zone
                x: 6
                y: 12
                width: parent.width - 12
                height: Math.min(contentHeight, win.height > 0
                    ? win.height - 2 * win.topGap - 24 : contentHeight)
                contentWidth: width
                contentHeight: view.implicitHeight
                clip: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height + 1

                function reveal(item) {
                    var p = item
                    while (p && p !== view)
                        p = p.parent
                    if (!p)
                        return
                    var y = item.mapToItem(view, 0, 0).y
                    if (y < contentY)
                        contentY = Math.max(0, y - 4)
                    else if (y + item.height > contentY + height)
                        contentY = Math.min(contentHeight - height, y + item.height - height + 4)
                }
                Connections {
                    target: zone.Window.window
                    function onActiveFocusItemChanged() {
                        var focusItem = zone.Window.activeFocusItem
                        if (focusItem)
                            zone.reveal(focusItem)
                    }
                }

                Loader {
                    id: view
                    x: 6
                    width: zone.width - 12
                    sourceComponent: ShellState.subview === "wifi" ? wifiView
                        : (ShellState.subview === "bluetooth" ? bluetoothView
                        : (ShellState.subview === "audio" ? audioView : mainView))
                    onSourceComponentChanged: zone.contentY = 0
                }
            }
        }
    }

    Component { id: mainView; ControlMain {} }
    Component { id: wifiView; SubviewWifi {} }
    Component { id: bluetoothView; SubviewBluetooth {} }
    Component { id: audioView; SubviewAudio {} }
}
