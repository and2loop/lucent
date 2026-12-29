// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Services.SystemTray

Popup {
    id: win

    keyName: "tray"
    spaceNames: "quickshell-tray"
    blurRadius: Theme.menuRadius
    blurTarget: glass
    originButton: ShellState.barButton("tray", ShellState.trayScreen)

    readonly property int columnList: 4
    readonly property int slot: 44
    readonly property int edgeGap: 8
    readonly property int numItems: ItemsTray.items.length

    readonly property int rows: Math.max(1, Math.ceil(numItems / columnList))
    readonly property int colsUsed: Math.max(3, Math.min(columnList, numItems))

    function moveFocus(forward) {
        var current = root.Window.activeFocusItem
        var fromValue = current && current !== root ? current : root
        var next = fromValue.nextItemInFocusChain(forward)
        if (next)
            next.forceActiveFocus()
    }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onUpPressed: win.moveFocus(false)
        Keys.onDownPressed: win.moveFocus(true)
        Keys.onLeftPressed: win.moveFocus(false)
        Keys.onRightPressed: win.moveFocus(true)

        Glass {
            alpha: Theme.menuOpacity
            id: glass
            elevation: 3
            cornerRadius: Theme.menuRadius
            width: Math.max(win.colsUsed * win.slot, clipboardRow.neededWidth) + 24
            height: bodyText.implicitHeight + 20

            x: Math.max(win.edgeGap, Math.min(win.width - width - win.edgeGap, ShellState.trayX - width / 2))
            y: 8 - (1 - win.popupEntrance) * Theme.shiftPopup
            opacity: win.popupOpacity
            transformOrigin: Item.Top
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
            Accessible.role: Accessible.Pane
            Accessible.name: I18n.t("tray.title")

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Column {
                id: bodyText
                x: 12
                y: 10
                width: parent.width - 24
                spacing: 4

                Label {
                    x: 2
                    height: 18
                    kindName: "eyebrow"
                    text: I18n.t("tray.title")
                }

                Label {
                    visible: win.numItems === 0
                    width: parent.width
                    height: 40
                    kindName: "meta"
                    wrapMode: Text.WordWrap
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.t("tray.none")
                }

                Grid {
                    id: lattice
                    visible: win.numItems > 0
                    columns: win.columnList
                    spacing: 0
                    anchors.horizontalCenter: parent.horizontalCenter

                    Repeater {
                        model: ItemsTray.items

                        Rectangle {
                            id: trayItem
                            required property var modelData
                            readonly property string label: {
                                var t = modelData ? (modelData.tooltipTitle || modelData.title || modelData.id || "") : ""
                                return String(t).trim()
                            }
                            readonly property string desc: modelData && modelData.tooltipDescription
                                ? String(modelData.tooltipDescription).trim() : ""
                            readonly property string tooltipText: desc !== "" && desc !== label
                                ? label + " · " + desc : label

                            function enable() {
                                var it = trayItem.modelData
                                if (!it)
                                    return
                                if (it.onlyMenu && it.hasMenu) {
                                    menuAnchor.open()
                                } else {
                                    it.activate()
                                    ShellState.closeTray(true)
                                }
                            }

                            width: win.slot
                            height: win.slot
                            radius: Theme.capsule(height)
                            color: area.pressed ? Theme.pressed : (area.containsMouse || activeFocus ? Theme.hover : "transparent")
                            scale: area.pressed && !Theme.reduceMotion ? 0.94 : 1
                            Behavior on scale {
                                enabled: !Theme.reduceMotion
                                NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                            }
                            Behavior on color {
                                enabled: !Theme.reduceMotion
                                ColorAnimation { duration: 140 }
                            }
                            activeFocusOnTab: true
                            Keys.onReturnPressed: trayItem.enable()
                            Keys.onEnterPressed: trayItem.enable()
                            Keys.onSpacePressed: trayItem.enable()
                            Keys.onMenuPressed: if (modelData && modelData.hasMenu) menuAnchor.open()
                            Accessible.role: Accessible.Button
                            Accessible.name: trayItem.label !== "" ? trayItem.label : I18n.t("tray.icon")
                            Accessible.description: I18n.t("tray.help")
                            Accessible.focusable: true
                            Accessible.onPressAction: trayItem.enable()

                            Image {
                                anchors.centerIn: parent
                                width: 24
                                height: 24
                                sourceSize: Qt.size(48, 48)
                                source: trayItem.modelData ? trayItem.modelData.icon : ""
                                fillMode: Image.PreserveAspectFit
                                smooth: true
                                mipmap: true
                                asynchronous: true
                            }
                            Rectangle {
                                visible: trayItem.modelData && trayItem.modelData.status === Status.NeedsAttention
                                width: 6
                                height: 6
                                radius: 3
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.rightMargin: 8
                                anchors.topMargin: 8
                                color: Theme.coral
                            }

                            QsMenuAnchor {
                                id: menuAnchor
                                menu: trayItem.modelData ? trayItem.modelData.menu : null
                                anchor.window: win
                                anchor.item: trayItem
                            }

                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                                cursorShape: Qt.PointingHandCursor
                                onEntered: Sounds.playSound("hover")
                                onClicked: mouse => {
                                    var it = trayItem.modelData
                                    if (!it)
                                        return
                                    if (mouse.button === Qt.RightButton) {
                                        if (it.hasMenu)
                                            menuAnchor.open()
                                    } else if (mouse.button === Qt.MiddleButton) {
                                        it.secondaryActivate()
                                        ShellState.closeTray(true)
                                    } else {
                                        trayItem.enable()
                                    }
                                }
                                onWheel: wheel => {
                                    var it = trayItem.modelData
                                    if (!it)
                                        return
                                    if (wheel.angleDelta.y !== 0)
                                        it.scroll(wheel.angleDelta.y, false)
                                    else if (wheel.angleDelta.x !== 0)
                                        it.scroll(wheel.angleDelta.x, true)
                                }
                            }
                            FocusRing {
                                display: trayItem.activeFocus
                                cornerRadius: trayItem.radius
                                slack: 0
                            }
                            Tooltip {
                                goal: trayItem
                                isHovered: area.containsMouse && trayItem.tooltipText !== "" && !menuAnchor.visible
                                label: trayItem.tooltipText
                            }
                        }
                    }
                }

                Divider { above: 2; below: 2 }

                RowAccess {
                    id: clipboardRow
                    label: I18n.t("clipboard.title")
                    comboCaps: Shortcuts.comboOf("lucent-clipboard")
                    onEnable: {
                        Sounds.playSound("dock_click")
                        ShellState.openClipboard(win.screen ? win.screen.name : ShellState.trayScreen)
                    }
                    IcoClipboard {
                        anchors.fill: parent
                    }
                }
            }
        }
    }
}
