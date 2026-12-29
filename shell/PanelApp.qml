// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell

Popup {
    id: win

    keyName: "app"
    spaceNames: "quickshell-app"
    blurRadius: Theme.menuRadius
    blurTarget: glass
    originButton: ShellState.barButton("app", ShellState.appScreen)
    onAboutToClose: moreOpen = false

    readonly property int boxWidth: 248
    readonly property int margin: 8
    property bool moreOpen: false

    readonly property bool hasWindow: AppFocus.hasWindow
    readonly property int windowId: NiriState.focusedId
    readonly property var entry: AppFocus.entry
    readonly property string homeDir: Quickshell.env("HOME") || ""

    function windowAction(actionName) {
        ShellState.closeApp(true)
        ShellState.actionWindow(actionName, win.windowId)
    }
    function launch(order) {
        ShellState.closeApp(true)
        Sounds.playSound("dock_click")
        Launcher.open(order)
    }

    component Option: Rectangle {
        id: option
        property string label: ""
        property string keycap: ""
        property bool danger: false
        signal chosen()

        width: parent ? parent.width : 0
        height: 28
        radius: Theme.capsule(height)
        color: zone.containsMouse || activeFocus ? (danger ? Qt.alpha(Theme.coral, 0.14) : Theme.hoverSoft) : "transparent"
        activeFocusOnTab: true
        Keys.onReturnPressed: option.chosen()
        Keys.onEnterPressed: option.chosen()
        Keys.onSpacePressed: option.chosen()
        Accessible.role: Accessible.MenuItem
        Accessible.name: label
        Accessible.description: keycap !== "" ? I18n.t("dock.shortcut", { combo: keycap }) : ""
        Accessible.focusable: true
        Accessible.onPressAction: option.chosen()

        Label {
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, (option.keycap !== "" ? comboCaps.x - 8 : option.width - 12) - x)
            text: option.label
            color: option.danger ? Theme.coralText : Theme.text
            font.weight: Font.Normal
        }
        Label {
            id: comboCaps
            visible: option.keycap !== ""
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            kindName: "meta"
            color: zone.containsMouse || option.activeFocus ? Theme.text : Theme.dimmed
            text: option.keycap
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: option.chosen()
        }
        FocusRing {
            display: option.activeFocus
            cornerRadius: option.radius
            slack: 0
        }
    }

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

        Glass {
            alpha: Theme.menuOpacity
            id: glass
            elevation: 3
            cornerRadius: Theme.menuRadius
            revive: false
            width: win.boxWidth
            x: Math.round(Math.max(win.margin, Math.min(ShellState.appX, win.width - win.boxWidth - win.margin)))
            y: win.margin - (1 - win.popupEntrance) * Theme.shiftPopup
            opacity: win.popupOpacity
            transformOrigin: Item.TopLeft
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
            height: content.implicitHeight + 8 + 8

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.forceActiveFocus()
            }

            Column {
                id: content
                x: 6
                y: 8
                width: parent.width - 12

                Item {
                    width: parent.width
                    height: 42

                    Image {
                        id: iconName
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: AppFocus.iconPath !== ""
                        width: visible ? 24 : 0
                        height: 24
                        sourceSize: Qt.size(48, 48)
                        source: AppFocus.iconPath
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                    }
                    Column {
                        anchors.left: iconName.right
                        anchors.leftMargin: iconName.visible ? 10 : 0
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Label {
                            width: parent.width
                            font.weight: Font.Bold
                            text: AppFocus.label
                        }
                        Label {
                            width: parent.width
                            kindName: "meta"
                            visible: win.hasWindow
                            text: AppFocus.title !== "" ? AppFocus.title : I18n.t("app.no_title")
                        }
                    }
                }

                Column {
                    width: parent.width
                    visible: win.hasWindow

                    Column {
                        width: parent.width
                        visible: win.entry !== null && win.entry !== undefined
                        Divider { above: 4; below: 2 }
                        Repeater {
                            model: AppFocus.actionList
                            Option {
                                required property var modelData
                                label: modelData.label
                                onChosen: {
                                    var e = win.entry
                                    var a = modelData.actionName
                                    ShellState.closeApp(true)
                                    Sounds.playSound("dock_click")
                                    Launcher.openAction(e, a)
                                }
                            }
                        }
                        Option {
                            visible: AppFocus.actionList.length === 0
                            label: I18n.t("app.new_window")
                            onChosen: {
                                var e = win.entry
                                ShellState.closeApp(true)
                                Sounds.playSound("dock_click")
                                Launcher.openEntry(e)
                            }
                        }
                    }

                    Divider { above: 4; below: 2 }
                    Label {
                        x: 12
                        height: 22
                        verticalAlignment: Text.AlignVCenter
                        kindName: "eyebrow"
                        text: I18n.t("cap.window")
                    }
                    Option {
                        label: I18n.t("bar.minimize")
                        keycap: Shortcuts.comboOf("lucent-minimize")
                        onChosen: {
                            ShellState.closeApp(true)
                            NiriState.minimizeWindow(win.windowId)
                        }
                    }
                    Option {
                        label: NiriState.floatingFocused ? I18n.t("app.leave_float") : I18n.t("app.float")
                        keycap: Shortcuts.comboOf("toggle-window-floating")
                        onChosen: win.windowAction("toggle-window-floating")
                    }
                    Option {
                        label: I18n.t("app.fullscreen")
                        keycap: Shortcuts.comboOf("fullscreen-window")
                        onChosen: win.windowAction("fullscreen-window")
                    }
                    Option {
                        label: I18n.t("app.maximize")
                        keycap: Shortcuts.comboOf("maximize-column")
                        onChosen: win.windowAction("maximize-column")
                    }

                    Option {
                        visible: !NiriState.floatingFocused
                        label: I18n.t("app.width")
                        keycap: Shortcuts.comboOf("switch-preset-column-width")
                        onChosen: win.windowAction("switch-preset-column-width")
                    }

                    Item {
                        width: parent.width
                        height: 28
                        Label {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, desktopButtons.x - x - 6)
                            text: I18n.t("app.move_desktop")
                            font.weight: Font.Normal
                        }
                        Row {
                            id: desktopButtons
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Repeater {
                                model: [
                                    { glyph: "◂", label: I18n.t("app.desktop_previous"), actionName: "move-column-to-workspace-up" },
                                    { glyph: "▸", label: I18n.t("app.desktop_next"), actionName: "move-column-to-workspace-down" }
                                ]
                                Rectangle {
                                    id: escapeButton
                                    required property var modelData
                                    width: 28
                                    height: 24
                                    radius: Theme.capsule(height)
                                    color: escapeArea.pressed ? Theme.pressed
                                        : (escapeArea.containsMouse || activeFocus ? Theme.hoverSoft : Theme.tooltip)
                                    activeFocusOnTab: true
                                    Keys.onReturnPressed: win.windowAction(escapeButton.modelData.actionName)
                                    Keys.onEnterPressed: win.windowAction(escapeButton.modelData.actionName)
                                    Keys.onSpacePressed: win.windowAction(escapeButton.modelData.actionName)
                                    Accessible.role: Accessible.Button
                                    Accessible.name: escapeButton.modelData.label
                                    Accessible.description: Shortcuts.comboOf(escapeButton.modelData.actionName)
                                    Accessible.focusable: true
                                    Accessible.onPressAction: win.windowAction(escapeButton.modelData.actionName)
                                    Label {
                                        anchors.centerIn: parent
                                        elide: Text.ElideNone
                                        text: escapeButton.modelData.glyph
                                        font.weight: Font.Bold
                                    }
                                    MouseArea {
                                        id: escapeArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: win.windowAction(escapeButton.modelData.actionName)
                                    }
                                    FocusRing {
                                        display: escapeButton.activeFocus
                                        cornerRadius: escapeButton.radius
                                        slack: 0
                                    }
                                }
                            }
                        }
                    }

                    Option {
                        label: I18n.t("app.more")
                        keycap: win.moreOpen ? "▾" : "▸"
                        Accessible.description: win.moreOpen ? I18n.t("app.collapse") : I18n.t("app.expand")
                        onChosen: {
                            win.moreOpen = !win.moreOpen
                            Sounds.playSound("toggle")
                        }
                    }
                    Column {
                        width: parent.width
                        visible: win.moreOpen
                        Option {
                            label: I18n.t("app.recenter")
                            keycap: Shortcuts.comboOf("center-column")
                            onChosen: win.windowAction("center-column")
                        }
                        Option {
                            label: I18n.t("app.capture_window")
                            keycap: Shortcuts.comboOf("screenshot-window")
                            onChosen: win.windowAction("screenshot-window")
                        }
                    }
                    Divider { above: 3; below: 3 }
                    Option {
                        label: I18n.t("bar.close_window")
                        keycap: Shortcuts.comboOf("close-window")
                        danger: true
                        onChosen: win.windowAction("close-window")
                    }
                }

                Column {
                    width: parent.width
                    visible: !win.hasWindow
                    Divider { above: 4; below: 4 }
                    Option {
                        label: I18n.t("app.open_files")
                        keycap: Shortcuts.comboOf("files")
                        onChosen: win.launch(DefaultApps.files.order.concat(win.homeDir))
                    }
                    Option {
                        label: I18n.t("app.terminal")
                        keycap: Shortcuts.comboOf("terminal")
                        onChosen: win.launch(DefaultApps.terminal.order)
                    }
                    Option {
                        label: I18n.t("app.overview")
                        keycap: Shortcuts.comboOf("toggle-overview")
                        onChosen: {
                            ShellState.closeApp(true)
                            ShellState.launch([Paths.niri, "msg", "action", "toggle-overview"])
                        }
                    }
                    Option {
                        label: Theme.night ? I18n.t("app.mode_day") : I18n.t("app.mode_night")
                        keycap: Shortcuts.comboOf("lucent-mode")
                        onChosen: {
                            ShellState.closeApp(true)
                            ShellState.setMode(Theme.night ? "day" : "night")
                        }
                    }
                }
            }
        }
    }
}
