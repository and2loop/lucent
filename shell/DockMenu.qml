// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell

Popup {
    id: win

    keyName: "dockMenu"
    spaceNames: "quickshell-dock-menu"
    blurRadius: Theme.menuRadius
    modeExclusion: ExclusionMode.Ignore
    blurTarget: glass
    readonly property bool contextual: ShellState.dockMenuY >= 0
    originX: contextual ? -1 : ShellState.dockMenuX
    originWidth: contextual ? 0 : 48
    fromDown: !contextual

    readonly property int boxWidth: 244
    readonly property int edgeGap: 12

    readonly property int baseY: 80

    readonly property var app: ShellState.dockMenuApp ? (DockApps.payload.lookup[ShellState.dockMenuApp.keyName] || ShellState.dockMenuApp) : null
    readonly property var appState: {
        var _ = NiriState.windowsRevision + NiriState.titlesRevision
        return app && NiriState.available
            ? NiriState.appState(app.appIds)
            : ({ total: 0, shown: 0, minimized: 0, isFocused: false, items: [] })
    }

    readonly property int windowsListed: DockApps.menuByKeyboard && appState.total >= 2 ? appState.total : 0

    function moveFocus(forward) {
        var current = root.Window.activeFocusItem
        var fromValue = current && current !== root ? current : root
        var next = fromValue.nextItemInFocusChain(forward)

        if (next === pinOption && fromValue === root && win.app && win.app.isPinned)
            next = next.nextItemInFocusChain(forward)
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
            width: win.boxWidth
            height: content.implicitHeight + 16
            readonly property real minY: Theme.barExclusive + 8
            readonly property bool flipsX: win.contextual && (ShellState.dockMenuX + width + win.edgeGap > win.width)
            readonly property bool flipsY: win.contextual && (ShellState.dockMenuY + height + win.edgeGap > win.height)
            readonly property real posX: win.contextual
                ? Math.max(win.edgeGap, Math.min(win.width - width - win.edgeGap,
                    flipsX ? ShellState.dockMenuX - width : ShellState.dockMenuX))
                : Math.max(win.edgeGap, Math.min(win.width - width - win.edgeGap,
                    ShellState.dockMenuX - width / 2))
            readonly property real posY: win.contextual
                ? Math.max(minY, Math.min(Math.max(minY, win.height - win.edgeGap - height),
                    flipsY ? ShellState.dockMenuY - height : ShellState.dockMenuY))
                : win.height - win.baseY - height
            readonly property real shift: win.contextual
                ? (flipsY ? 1 : -1) * (1 - win.popupEntrance) * Theme.shiftPopup
                : (1 - win.popupEntrance) * Theme.shiftPopup
            x: Math.round(posX)
            y: Math.round(posY + shift)
            opacity: win.popupOpacity
            transformOrigin: !win.contextual ? Item.Bottom
                : (flipsY ? (flipsX ? Item.BottomRight : Item.BottomLeft)
                           : (flipsX ? Item.TopRight : Item.TopLeft))
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Column {
                id: content
                x: 8
                y: 8
                width: parent.width - 16
                spacing: 2

                Item {
                    width: parent.width
                    height: 30
                    Row {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        DockIcon {
                            width: 18
                            height: 18
                            anchors.verticalCenter: parent.verticalCenter
                            source: win.app ? win.app.iconName : ""
                            label: win.app ? win.app.label : ""
                        }
                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            font.weight: Font.Bold
                            text: win.app ? win.app.label : ""
                        }
                    }
                }

                Divider { above: 2; below: 2 }

                Repeater {
                    model: win.windowsListed
                    OptionDock {
                        required property int index
                        readonly property var v: win.appState.items[index]
                            || ({ id: -1, title: "", isMinimized: false, isFocused: false })
                        label: v.title || (win.app ? win.app.label : I18n.t("cap.window"))
                        meta: v.isMinimized ? I18n.t("dock.minimized") : (v.isFocused ? I18n.t("dock.state_active") : "")
                        onChosen: {
                            var id = v.id, min = v.isMinimized
                            ShellState.closeDockMenu(true)
                            Sounds.playSound("dock_click")
                            if (min)
                                NiriState.restoreWindow(id)
                            else
                                ShellState.actionWindow("focus-window", id)
                        }
                    }
                }
                Divider {
                    visible: win.windowsListed > 0
                    above: 2
                    below: 2
                }

                OptionDock {
                    visible: win.app !== null && win.app.order.length > 0
                    label: I18n.t("app.new_window")
                    onChosen: {
                        var a = win.app
                        ShellState.closeDockMenu(true)
                        if (a) {
                            Sounds.playSound("dock_click")
                            Launcher.open(a.order, "", a.label, a.keyName)
                        }
                    }
                }

                OptionDock {
                    id: pinOption
                    visible: win.app !== null && win.app.pinnable === true
                    label: win.app && win.app.isPinned ? I18n.t("dock.unpin") : I18n.t("dock.pin")
                    onChosen: {
                        var a = win.app, p = ShellState.dockMenuScreen
                        ShellState.closeDockMenu(true)
                        if (a.isPinned) {
                            var neighbor = DockApps.neighbor(a.keyName)
                            DockApps.remove(a.keyName)
                            DockApps.returnToDock(p, neighbor)
                        } else {
                            DockApps.place(a.keyName)
                            DockApps.returnToDock(p, a.keyName)
                        }
                    }
                }

                OptionDock {
                    visible: win.appState.minimized > 0
                    label: win.appState.minimized > 1 ? I18n.t("dock.restore_all") : I18n.t("dock.restore_window")
                    onChosen: {
                        var ids = win.appState.items.filter(function (v) { return v.isMinimized })
                            .map(function (v) { return v.id })
                        ShellState.closeDockMenu(true)
                        Sounds.playSound("dock_click")
                        NiriState.restoreWindows(ids)
                    }
                }

                Divider {
                    visible: win.appState.total > 0
                    above: 2
                    below: 2
                }

                OptionDock {
                    visible: win.appState.total > 0
                    danger: true
                    label: win.appState.total > 1 ? I18n.t("dock.close_all", { n: win.appState.total })
                        : I18n.t("dock.close_window")
                    onChosen: {
                        var items = win.appState.items
                        ShellState.closeDockMenu(true)
                        for (var i = 0; i < items.length; i++)
                            ShellState.actionWindow("close-window", items[i].id)
                    }
                }
            }
        }
    }

    component OptionDock: Rectangle {
        id: op
        property string label: ""
        property string meta: ""
        property bool danger: false
        signal chosen()

        width: parent.width
        height: 28
        radius: Theme.capsule(height)
        opacity: enabled ? 1 : 0.4
        color: optionArea.pressed ? Theme.pressed : (optionArea.containsMouse || activeFocus ? Theme.hoverSoft : "transparent")
        activeFocusOnTab: true
        Keys.onReturnPressed: if (op.enabled) op.chosen()
        Keys.onEnterPressed: if (op.enabled) op.chosen()
        Keys.onSpacePressed: if (op.enabled) op.chosen()
        Accessible.role: Accessible.MenuItem
        Accessible.name: op.label
        Accessible.description: op.meta
        Accessible.focusable: true
        Accessible.onPressAction: if (op.enabled) op.chosen()

        Label {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: txtMeta.visible ? txtMeta.left : parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: op.danger ? Theme.coralText : Theme.text
            text: op.label
        }
        Label {
            id: txtMeta
            visible: op.meta !== ""
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            kindName: "meta"
            text: op.meta
        }
        MouseArea {
            id: optionArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: op.enabled
            onClicked: op.chosen()
        }
        FocusRing {
            display: op.activeFocus
            cornerRadius: op.radius
            slack: 0
        }
    }
}
