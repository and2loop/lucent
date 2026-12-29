// SPDX-License-Identifier: GPL-3.0-or-later
// The start menu: places, applications, session actions.

import QtQuick
import Quickshell
import Quickshell.Widgets

Popup {
    id: win

    keyName: "startMenu"
    spaceNames: "quickshell-startMenu"
    blurRadius: Theme.panelRadius
    handleEscape: false
    blurTarget: glass
    originButton: ShellState.barButton("startMenu", ShellState.startScreen)
    onAboutToClose: cancelPending()

    readonly property int boxWidth: Math.round(356 * Math.max(1, Theme.textScale))
    readonly property int marginLeft: 8
    readonly property int topGap: 8

    property int tab: 0
    readonly property var tabNames: [I18n.t("start.apps"), I18n.t("start.places"), I18n.t("start.system")]
    function goToTab(i, muted) {
        var n = (i + 3) % 3
        if (n === tab)
            return
        tab = n
        if (!muted)
            Sounds.playSound("toggle")
    }

    readonly property string homeDir: Quickshell.env("HOME") || ""
    function main(label) {
        for (var i = 0; i < ShellState.mainApps.length; i++)
            if (ShellState.mainApps[i].label === label)
                return ShellState.mainApps[i]
        return null
    }

    readonly property var modelApps: ShellState.mainApps.map(a => ({ label: a.label, iconName: a.iconName, actionName: "app:" + a.label }))
        .concat([{ label: I18n.t("cc.settings"), iconName: Paths.iconSettings, actionName: "settings" }])
    readonly property var modelPlaces: [
        { label: I18n.t("start.personal"), iconName: "user-home", actionName: "route:" + homeDir },
        { label: I18n.t("start.projects"), iconName: "text-x-script", actionName: "route:" + homeDir + "/Projects" },
        { label: I18n.t("start.downloads"), iconName: "folder-download", actionName: "route:" + homeDir + "/Downloads" },
        { label: I18n.t("start.documents"), iconName: "folder-documents", actionName: "route:" + homeDir + "/Documents" },
        { label: I18n.t("start.screenshots"), iconName: "folder-pictures", actionName: "route:" + homeDir + "/Pictures/Screenshots" },
        { label: I18n.t("start.music"), iconName: "folder-music", actionName: "route:" + homeDir + "/Music" },
        { label: I18n.t("start.trash"), iconName: "user-trash", actionName: "route:trash:/" }
    ]
    readonly property var modelSystem: [
        { label: I18n.t("clipboard.title"), iconName: "edit-paste", actionName: "clipboard" },
        { label: I18n.t("start.shortcuts"), iconName: "preferences-desktop-keyboard-shortcut", actionName: "shortcuts" },
        { label: I18n.t("cc.settings"), iconName: Paths.iconSettings, actionName: "settings" },
        { label: I18n.t("start.sound"), glyph: cAudio, actionName: "panel:audio" },
        { label: I18n.t("start.network"), glyph: cNet, actionName: "panel:wifi" },
        { label: I18n.t("start.battery"), glyph: cEnergy, actionName: "panel:" },
        { label: I18n.t("start.theme"), glyph: cAmbience, actionName: "theme" },
        { label: I18n.t("cc.brightness"), glyph: cBrightness, actionName: "panel:" }
    ]
    readonly property var modelCurrent: [modelApps, modelPlaces, modelSystem][tab]

    Component { id: cBrightness; IcoBrightness { color: Theme.link } }
    Component { id: cAudio; IcoAudio { volume: 70; color: Theme.link } }
    Component { id: cNet; IcoNet { level: 3; color: Theme.link } }
    Component { id: cEnergy; IcoBattery { percent: ShellState.batteryInfo >= 0 ? ShellState.batteryInfo : 80; charging: ShellState.charging; color: Theme.link } }
    Component { id: cAmbience; IcoAmbience { color: Theme.link } }

    function trigger(keyName, label) {
        var p = ShellState.startScreen
        var k = keyName.indexOf(":")
        var kindName = k < 0 ? keyName : keyName.slice(0, k)
        var argument = k < 0 ? "" : keyName.slice(k + 1)
        if (kindName === "app") {
            var a = main(argument)
            if (a) {
                Sounds.playSound("dock_click")
                run(a.order, a.label)
            }
        } else if (kindName === "settings") {
            ShellState.openSettings("")
        } else if (kindName === "path") {
            Sounds.playSound("dock_click")
            run(DefaultApps.files.order.concat(argument), label || DefaultApps.files.label)
        } else if (kindName === "clipboard") {
            ShellState.openClipboard(p)
        } else if (kindName === "shortcuts") {
            ShellState.openShortcuts(p)
        } else if (kindName === "panel") {
            ShellState.open(argument, p)
        } else if (kindName === "theme") {
            ShellState.closeStart(true)
            ShellState.setMode(Theme.night ? "day" : "night")
        }
    }

    property string pending: ""
    property real pendingFrom: 0
    readonly property int waitConfirm: 400
    readonly property var questions: ({ quit: I18n.t("session.conf_quit"), restart: I18n.t("session.conf_restart"), shutdown: I18n.t("session.conf_poweroff") })
    Timer {
        id: pendingExpiry
        interval: 4000
        onTriggered: win.cancelPending()
    }
    function pressSession(d, repeat) {
        if (repeat)
            return
        if (d.confirm && pending !== d.kindName) {
            pending = d.kindName
            pendingFrom = Date.now()
            pendingExpiry.restart()
            Sounds.playSound("toggle")
            Gray.ask()
            return
        }
        if (d.confirm && Date.now() - pendingFrom < waitConfirm)
            return
        pending = ""
        pendingExpiry.stop()

        if (d.confirm && Gray.confirm()) {
            Launcher.open(d.order, "", "")
            return
        }
        Gray.remove()
        run(d.order)
    }
    function cancelPending() {
        pendingExpiry.stop()
        Gray.release()
        pending = ""
    }
    Component.onDestruction: Gray.release()

    property int lastTile: 0
    function tile(i) {
        return tileRepeater.itemAt(Math.max(0, Math.min(tileRepeater.count - 1, i)))
    }
    function elementFooter(j) {
        return j === 0 ? allApps : sessionRepeater.itemAt(j - 1)
    }
    function focusRingAt() {
        if (chip.activeFocus)
            return { zone: "tabs", i: 0 }
        for (var i = 0; i < tileRepeater.count; i++)
            if (tileRepeater.itemAt(i) && tileRepeater.itemAt(i).activeFocus)
                return { zone: "lattice", i: i }
        if (allApps.activeFocus)
            return { zone: "footer", i: 0 }
        for (var j = 0; j < sessionRepeater.count; j++)
            if (sessionRepeater.itemAt(j) && sessionRepeater.itemAt(j).activeFocus)
                return { zone: "footer", i: j + 1 }
        return { zone: "", i: 0 }
    }
    function focusFooter(j) {
        var minimum = pending !== "" ? 1 : 0
        elementFooter(Math.max(minimum, Math.min(5, j))).forceActiveFocus()
    }

    function browse(dx, dy) {
        var f = focusRingAt()
        if (f.zone === "" || f.zone === "tabs") {
            if (dx !== 0) {
                goToTab(tab + dx)
                return true
            }
            if (dy > 0) {
                tile(f.zone === "" ? 0 : lastTile % 4).forceActiveFocus()
                return true
            }
            return false
        }
        if (f.zone === "lattice") {
            var n = tileRepeater.count, i = f.i
            if (dx !== 0) {
                tile(i + dx).forceActiveFocus()
            } else if (dy < 0) {
                if (i < 4)
                    chip.forceActiveFocus()
                else
                    tile(i - 4).forceActiveFocus()
            } else if (dy > 0) {
                if (i + 4 < n)
                    tile(i + 4).forceActiveFocus()
                else
                    focusFooter((i % 4) === 0 ? 0 : (i % 4) + 2)
            }
            return true
        }
        if (f.zone === "footer") {
            if (dx !== 0)
                focusFooter(f.i + dx)
            else if (dy < 0)
                tile(f.i === 0 ? 4 : Math.min(7, f.i + 2)).forceActiveFocus()
            return dx !== 0 || dy < 0
        }
        return false
    }

    function run(order, label) {
        ShellState.closeStart(true)
        Launcher.open(order, "", label || "")
    }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (win.pending !== "")
                win.cancelPending()
            else
                ShellState.closeStart()
        }
        Keys.onLeftPressed: win.browse(-1, 0)
        Keys.onRightPressed: win.browse(1, 0)
        Keys.onUpPressed: win.browse(0, -1)
        Keys.onDownPressed: win.browse(0, 1)

        Keys.onTabPressed: win.tile(0).forceActiveFocus()
        Keys.onBacktabPressed: win.focusFooter(5)

        Glass {
            id: glass
            elevation: 3
            cornerRadius: Theme.panelRadius
            width: win.boxWidth
            x: win.marginLeft

            y: win.topGap - (1 - win.popupEntrance) * Theme.shiftPopup
            opacity: win.popupOpacity
            transformOrigin: Item.TopLeft
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
            height: content.implicitHeight + 12 + 10

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: root.forceActiveFocus()
            }

            Column {
                id: content
                x: 12
                y: 12
                width: parent.width - 24
                spacing: 10

                Item {
                    width: parent.width
                    height: 36

                    Item {
                        id: avatar
                        width: 34
                        height: 34
                        anchors.verticalCenter: parent.verticalCenter
                        DefaultAvatar {
                            anchors.fill: parent
                            visible: avatarPhoto.status !== Image.Ready
                        }
                        ClippingRectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            Image {
                                id: avatarPhoto
                                anchors.fill: parent
                                source: Paths.avatar !== "" ? "file://" + Paths.avatar : ""
                                sourceSize.width: 68
                                fillMode: Image.PreserveAspectCrop
                                smooth: true
                                mipmap: true
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "transparent"
                            border.width: 1
                            border.color: Theme.glassBorder
                        }
                    }
                    Column {
                        anchors.left: avatar.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Label {
                            width: parent.width
                            font.weight: Font.Bold
                            text: Paths.user + "@" + Paths.machine
                        }
                        Label {
                            width: parent.width
                            kindName: "meta"
                            text: Paths.system
                        }
                    }
                }

                Rectangle {
                    id: chip
                    width: parent.width
                    height: 30
                    radius: 15
                    color: Theme.tooltip
                    readonly property real width3: (width - 6) / 3

                    activeFocusOnTab: true
                    Accessible.role: Accessible.PageTabList
                    Accessible.name: I18n.t("start.tabs")
                    Accessible.description: I18n.t("start.tab", { name: win.tabNames[win.tab] })
                    Accessible.focusable: true
                    FocusRing {
                        display: chip.activeFocus
                        cornerRadius: chip.radius
                    }

                    Rectangle {
                        x: 3 + win.tab * chip.width3
                        y: 3
                        width: chip.width3
                        height: parent.height - 6
                        radius: height / 2
                        color: "transparent"
                        Relief {
                            anchors.fill: parent
                            radius: height / 2
                            isOn: true
                        }
                        Behavior on x {
                            enabled: win.motion
                            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                        }
                    }
                    Repeater {
                        model: win.tabNames
                        Item {
                            id: segment
                            required property string modelData
                            required property int index
                            x: 3 + index * chip.width3
                            y: 3
                            width: chip.width3
                            height: chip.height - 6
                            Accessible.role: Accessible.PageTab
                            Accessible.name: segment.modelData
                            Accessible.selected: win.tab === segment.index
                            Accessible.onPressAction: win.goToTab(segment.index)
                            Label {
                                anchors.centerIn: parent
                                width: Math.min(implicitWidth, parent.width - 8)
                                horizontalAlignment: Text.AlignHCenter
                                color: win.tab === segment.index ? Theme.textOnAccent
                                    : (segmentArea.containsMouse ? Theme.text : Theme.dimmed)
                                font.weight: win.tab === segment.index ? Font.Bold : Font.DemiBold
                                text: segment.modelData
                            }
                            MouseArea {
                                id: segmentArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    win.goToTab(segment.index)
                                    root.forceActiveFocus()
                                }
                            }
                        }
                    }
                }

                Grid {
                    id: lattice
                    columns: 4
                    spacing: 4
                    width: parent.width
                    opacity: 1

                    Repeater {
                        id: tileRepeater
                        model: win.modelCurrent
                        Tile {
                            required property int index
                            onActiveFocusChanged: if (activeFocus) win.lastTile = index
                            required property var modelData
                            width: (lattice.width - 3 * lattice.spacing) / 4
                            label: modelData.label
                            iconName: modelData.iconName || ""
                            glyph: modelData.glyph || null
                            onPressed: win.trigger(modelData.actionName, modelData.label)
                            onMenuRequested: (px, py) => {
                                var a = modelData.actionName
                                if (a.indexOf("app:") === 0) {
                                    var p = mapToItem(null, px, py)
                                    var offsetY = win.screen ? Math.max(0, win.screen.height - win.height) : 0
                                    DockApps.menuOf(a.slice(4), ShellState.startScreen, p.x, p.y + offsetY)
                                }
                            }
                        }
                    }

                    Connections {
                        target: win
                        function onTabChanged() {
                            if (win.motion && win.appearance >= 1) {
                                lattice.opacity = 0
                                fadeGrid.restart()
                            }
                        }
                    }
                    NumberAnimation {
                        id: fadeGrid
                        target: lattice
                        property: "opacity"
                        to: 1
                        duration: Theme.durTone
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.curveExit
                    }
                }

                Divider { above: 0; below: 0 }
                Item {
                    width: parent.width
                    height: 34

                    Label {
                        id: question
                        anchors.left: parent.left
                        anchors.leftMargin: 4
                        anchors.right: sessionRow.left
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        visible: win.pending !== ""
                        color: Theme.coralText
                        font.weight: Font.Bold
                        Accessible.role: Accessible.AlertMessage
                        Accessible.name: text
                        text: win.questions[win.pending] || ""
                    }
                    Rectangle {
                        id: allApps
                        visible: win.pending === ""
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: wholeRow.implicitWidth + 20
                        height: 28
                        radius: 14
                        color: "transparent"
                        activeFocusOnTab: true
                        Relief {
                            anchors.fill: parent
                            radius: 14
                            isHovered: wholeArea.containsMouse || allApps.activeFocus
                            sunken: wholeArea.pressed
                        }
                        Keys.onReturnPressed: ShellState.openSpotlight(ShellState.startScreen, "")
                        Keys.onEnterPressed: ShellState.openSpotlight(ShellState.startScreen, "")
                        Keys.onSpacePressed: ShellState.openSpotlight(ShellState.startScreen, "")
                        Accessible.role: Accessible.Button
                        Accessible.name: I18n.t("action.search")
                        Accessible.description: "Alt+" + I18n.phrase("Space")
                        Accessible.focusable: true
                        Accessible.onPressAction: ShellState.openSpotlight(ShellState.startScreen, "")
                        Behavior on color {
                            enabled: win.motion
                            ColorAnimation { duration: Theme.durTone }
                        }
                        Row {
                            id: wholeRow
                            anchors.centerIn: parent
                            spacing: 4
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                elide: Text.ElideNone
                                color: Theme.link
                                text: I18n.t("action.search")
                            }
                            IcoGlyph {
                                anchors.verticalCenter: parent.verticalCenter
                                kindName: "chevronRight"
                                width: 10
                                height: 10
                                thickness: 2.3
                                color: Theme.link
                            }
                        }
                        MouseArea {
                            id: wholeArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: Sounds.playSound("hover")
                            onClicked: ShellState.openSpotlight(ShellState.startScreen, "")
                        }
                        Tooltip {
                            goal: allApps
                            isHovered: wholeArea.containsMouse || allApps.activeFocus
                            label: I18n.language === "es" ? "Alt+Esp" : "Alt+Space"
                        }
                        FocusRing {
                            display: allApps.activeFocus
                            cornerRadius: allApps.radius
                        }
                    }

                    Row {
                        id: sessionRow
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 5

                        Repeater {
                            id: sessionRepeater
                            model: [
                                { kindName: "lock", tooltip: I18n.t("session.lock_shortcut"), order: [Paths.lock], danger: false, confirm: false },
                                { kindName: "quit", tooltip: I18n.t("session.log_out"), order: [Paths.niri, "msg", "action", "quit", "--skip-confirmation"], danger: false, confirm: true },
                                { kindName: "suspend", tooltip: I18n.t("session.suspend"), order: [Paths.systemctl, "suspend"], danger: false, confirm: false },
                                { kindName: "restart", tooltip: I18n.t("session.restart"), order: [Paths.systemctl, "reboot"], danger: false, confirm: true },
                                { kindName: "shutdown", tooltip: I18n.t("session.shut_down"), order: [Paths.systemctl, "poweroff"], danger: true, confirm: true }
                            ]

                            Item {
                                id: sessionButton
                                required property var modelData
                                readonly property bool asking: win.pending === modelData.kindName
                                readonly property color darkColor: asking ? Theme.gemPowerOffDark
                                    : (modelData.kindName === "lock" ? Theme.gemLockDark
                                    : (modelData.kindName === "quit" ? Theme.gemLogOutDark
                                    : (modelData.kindName === "suspend" ? Theme.gemSuspendDark
                                    : (modelData.kindName === "restart" ? Theme.gemRestartDark : Theme.gemPowerOffDark))))
                                readonly property color brightColor: asking ? Theme.gemPowerOffBright
                                    : (modelData.kindName === "lock" ? Theme.gemLockBright
                                    : (modelData.kindName === "quit" ? Theme.gemLogOutBright
                                    : (modelData.kindName === "suspend" ? Theme.gemSuspendBright
                                    : (modelData.kindName === "restart" ? Theme.gemRestartBright : Theme.gemPowerOffBright))))
                                width: 28
                                height: 28
                                activeFocusOnTab: true
                                Keys.onReturnPressed: event => win.pressSession(modelData, event.isAutoRepeat)
                                Keys.onEnterPressed: event => win.pressSession(modelData, event.isAutoRepeat)
                                Keys.onSpacePressed: event => win.pressSession(modelData, event.isAutoRepeat)
                                Accessible.role: Accessible.Button
                                Accessible.name: modelData.tooltip
                                Accessible.description: asking ? win.questions[modelData.kindName]
                                    : (modelData.confirm ? I18n.t("session.two_steps") : "")
                                Accessible.focusable: true
                                Accessible.onPressAction: win.pressSession(modelData)
                                scale: sessionArea.pressed && win.motion ? 0.93 : (sessionArea.containsMouse && win.motion ? 1.05 : 1)
                                Behavior on scale {
                                    enabled: win.motion
                                    NumberAnimation {
                                        duration: Theme.durTap
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Theme.curveExit
                                    }
                                }
                                GemSession {
                                    anchors.fill: parent
                                    baseDark: sessionButton.darkColor
                                    baseBright: sessionButton.brightColor
                                    kindName: sessionButton.modelData.kindName
                                    isHovered: sessionArea.containsMouse || sessionButton.activeFocus || sessionButton.asking
                                    sunken: sessionArea.pressed
                                }
                                MouseArea {
                                    id: sessionArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: Sounds.playSound("hover")
                                    onClicked: win.pressSession(sessionButton.modelData)
                                }
                                Tooltip {
                                    goal: sessionButton
                                    isHovered: (sessionArea.containsMouse || sessionButton.activeFocus) && !sessionButton.asking
                                    label: sessionButton.modelData.tooltip
                                }
                                FocusRing {
                                    display: sessionButton.activeFocus
                                    cornerRadius: 14
                                    slack: 1
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
