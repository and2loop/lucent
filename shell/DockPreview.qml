// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

// Window thumbnails shown when hovering a dock icon.
PanelWindow {
    id: win

    readonly property var app: ShellState.dockHoverApp ? (DockApps.payload.lookup[ShellState.dockHoverApp.keyName] || ShellState.dockHoverApp) : null
    readonly property bool isOpen: ShellState.dockHoverOpen
    readonly property bool motion: !Theme.reduceMotion
    readonly property var appState: {
        var _ = NiriState.windowsRevision + NiriState.titlesRevision
        return app && NiriState.available
            ? NiriState.appState(app.appIds)
            : ({ total: 0, shown: 0, minimized: 0, isFocused: false, items: [] })
    }
    readonly property var items: appState.items
    readonly property string outputName: screen ? screen.name : ""

    readonly property bool severalDesktops: {
        var _ = NiriState.windowsRevision
        return NiriState.desktopsOf(outputName).length > 1
    }
    property real appearance: 0
    readonly property bool reallyVisible: appearance > 0.5

    readonly property int cardWidth: 164
    readonly property int cardHeight: 116
    readonly property int bottomGap: 8 + 62 + 14
    readonly property int bridgeHeight: 14

    property var byId: Object.create(null)
    property string shownKey: ""

    property bool isPinned: false
    property real pinnedX: 0
    property real lastClosure: 0

    ListModel { id: listData }

    // While the pointer is inside and cards disappear, the panel is pinned so the
    // next close button stays under the cursor.
    function resync() {
        var keyName = app ? app.keyName : ""
        var lookup = Object.create(null)
        var ids = []
        for (var i = 0; i < items.length; i++) {
            lookup[items[i].id] = items[i]
            ids.push(items[i].id)
        }
        byId = lookup
        if (keyName !== shownKey) {
            shownKey = keyName
            isPinned = false
            listData.clear()
        } else if (isOpen && inside.hovered && ids.length < listData.count && ids.length > 0) {
            var atLeft = isPinned ? pinnedX : glass.centered
            var before = glass.widthOf(listData.count), after = glass.widthOf(ids.length)
            pinnedX = inside.point.position.x > atLeft + after - 10 ? atLeft + before - after : atLeft
            isPinned = true
        } else if (ids.length > listData.count) {
            isPinned = false
        }
        for (var j = listData.count - 1; j >= 0; j--)
            if (ids.indexOf(listData.get(j).windowId) < 0)
                listData.remove(j)
        for (var k = listData.count; k < ids.length; k++)
            listData.append({ windowId: ids[k] })
    }
    onItemsChanged: resync()
    onAppStateChanged: if (isOpen && appState.total < 1) ShellState.closeDockHover(true)

    Connections {
        target: ShellState
        function onDockHoverOnIcon() { win.isPinned = false }
    }

    function enable(v) {
        ShellState.closeDockHover(true)
        Sounds.playSound("dock_click")
        if (v.isMinimized)
            NiriState.restoreWindow(v.id)
        else
            ShellState.actionWindow("focus-window", v.id)
    }

    // Ignores a second click within 400 ms so a double click closes one window.
    function close(id) {
        var nowTime = Date.now()
        if (nowTime - lastClosure < 400)
            return
        lastClosure = nowTime
        ShellState.actionWindow("close-window", id)
    }

    anchors {
        bottom: true
        left: true
        right: true
    }
    implicitHeight: glass.height + bottomGap + 24
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "quickshell-dock-hover"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    BackgroundEffect.blurRegion: Region {
        item: win.reallyVisible ? Theme.blurZone(glass) : null
        radius: Theme.menuRadius
    }

    mask: Region {
        item: win.isOpen ? glass : null
        radius: Theme.menuRadius
        Region {
            item: win.isOpen ? bridge : null
        }
    }

    Component.onCompleted: {
        resync()
        if (win.motion)
            openAnim.start()
        else
            appearance = 1
    }
    onIsOpenChanged: {
        if (isOpen) {
            closeAnim.stop()
            openAnim.start()
        } else {
            openAnim.stop()
            closeAnim.start()
        }
    }
    NumberAnimation {
        id: openAnim
        target: win
        property: "appearance"
        to: 1
        duration: win.motion ? Theme.durShort : 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveExit
    }
    SequentialAnimation {
        id: closeAnim
        NumberAnimation {
            target: win
            property: "appearance"
            to: 0
            duration: win.motion ? Theme.durTap : 0
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theme.curveExit
        }
        ScriptAction {
            script: ShellState.endDockHover()
        }
    }

    HoverHandler {
        id: inside
        onHoveredChanged: {
            if (hovered)
                ShellState.keepDockHover()
            else
                ShellState.closeDockHover(false)
        }
    }

    Item {
        id: bridge
        x: glass.x
        width: glass.width

        y: glass.y + glass.height
        height: win.bridgeHeight
    }

    Glass {
        alpha: Theme.menuOpacity
        id: glass
        elevation: 3
        cornerRadius: Theme.menuRadius
        function widthOf(n) {
            return Math.min(win.width - 16, Math.max(1, n) * (win.cardWidth + 8) - 8 + 20)
        }

        readonly property real centered: Math.round(Math.max(8, Math.min(win.width - width - 8, ShellState.dockHoverX - width / 2)))
        width: widthOf(listData.count)
        height: win.cardHeight + 52
        x: win.isPinned ? win.pinnedX : centered
        y: win.height - win.bottomGap - height + (1 - win.appearance) * 10
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.Bottom
        scale: win.motion ? 0.94 + 0.06 * Math.max(0, Math.min(1, win.appearance)) : 1

        Behavior on x {
            enabled: win.motion && win.appearance >= 1
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
        Behavior on width {
            enabled: win.motion && win.appearance >= 1
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
        Accessible.role: Accessible.Pane
        Accessible.name: I18n.t("dock.windows_of", { name: win.app ? win.app.label : I18n.t("dock.the_app") })

        Label {
            x: 16
            y: 10
            width: parent.width - 32
            height: 22
            verticalAlignment: Text.AlignVCenter
            maximumLineCount: 1
            elide: Text.ElideRight
            text: win.app ? win.app.label : ""
        }

        ListView {
            id: strip
            x: 10
            y: 42
            width: parent.width - 20
            height: win.cardHeight
            orientation: ListView.Horizontal
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            spacing: 8
            model: listData

            remove: Transition {
                enabled: win.motion
                NumberAnimation { property: "opacity"; to: 0; duration: Theme.durTap }
            }
            displaced: Transition {
                enabled: win.motion
                NumberAnimation { property: "x"; duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                NumberAnimation { property: "opacity"; to: 1; duration: Theme.durTap }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.AllDevices
                onWheel: ev => strip.contentX = Math.max(0, Math.min(Math.max(0, strip.contentWidth - strip.width),
                    strip.contentX - (ev.angleDelta.y + ev.angleDelta.x)))
            }

            delegate: Rectangle {
                id: card
                required property int windowId
                readonly property var current: win.byId[windowId]

                property var v: ({ id: -1, title: "", isMinimized: false, isFocused: false, desktop: 0 })
                onCurrentChanged: if (current) v = current
                Component.onCompleted: if (current) v = current
                readonly property bool isHovered: zone.containsMouse || closeArea.containsMouse

                width: win.cardWidth
                height: win.cardHeight
                radius: Theme.cardRadius
                color: zone.pressed ? Theme.pressed
                    : (v.isFocused ? Theme.accentSoft : (isHovered ? Theme.hoverSoft : "transparent"))
                border.width: 1
                border.color: v.isFocused ? Theme.indicator : Theme.controlBorder
                Behavior on color {
                    enabled: win.motion
                    ColorAnimation { duration: Theme.durTone }
                }
                Accessible.role: Accessible.Button
                Accessible.name: (v.title || I18n.t("cap.window")) + (v.isMinimized ? I18n.t("dock.voice_minimized") : (v.isFocused ? I18n.t("dock.voice_active") : ""))
                Accessible.description: v.isMinimized ? I18n.t("dock.restore_tooltip") : I18n.t("dock.focus_tooltip")
                Accessible.onPressAction: win.enable(v)

                MouseArea {
                    id: zone
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => mouse.button === Qt.MiddleButton ? win.close(card.v.id) : win.enable(card.v)
                }

                Label {
                    x: 10
                    y: 12
                    width: parent.width - 10 - 34
                    height: 36
                    wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: card.v.title || (win.app ? win.app.label : I18n.t("cap.window"))
                }

                DockIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 50
                    width: 38
                    height: 38
                    source: win.app ? win.app.iconName : ""
                    label: win.app ? win.app.label : ""
                    opacity: card.v.isMinimized ? 0.45 : 1
                }

                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height - height - 7
                    kindName: "meta"
                    color: Theme.text
                    text: card.v.isMinimized ? I18n.t("dock.minimized")
                        : (card.v.isFocused ? I18n.t("dock.state_active")
                        : (win.severalDesktops && card.v.desktop > 0 ? I18n.t("dock.desktop_short", { n: card.v.desktop })
                        : I18n.t("dock.open")))
                }

                Rectangle {
                    x: parent.width - width - 7
                    y: 9
                    width: 24
                    height: 24
                    radius: 12
                    color: "transparent"
                    Rectangle {
                        anchors.fill: parent
                        radius: parent.radius
                        opacity: closeArea.containsMouse ? 1 : 0
                        visible: opacity > 0
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Theme.mix(Theme.gelCloseDark, Theme.shadowBlack, closeArea.pressed ? 0.30 : 0.14) }
                            GradientStop { position: 0.68; color: Theme.gelCloseDark }
                            GradientStop { position: 1.0; color: Theme.gelCloseBright }
                        }
                        Behavior on opacity {
                            enabled: win.motion
                            NumberAnimation { duration: Theme.durTone }
                        }
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.t("dock.close_named", { name: card.v.title || "" })
                    Accessible.onPressAction: win.close(card.v.id)
                    IcoGlyph {
                        anchors.centerIn: parent
                        kindName: "close"
                        width: 10
                        height: 10
                        thickness: 2.4
                        color: closeArea.containsMouse ? Theme.glowWhite : Theme.dimmed
                    }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.close(card.v.id)
                    }
                }
            }
        }
    }
}
