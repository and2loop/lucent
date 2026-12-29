// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Wayland

// Per-screen dock: hides over open windows, supports drag reordering and
// animates icons with a small spring simulation instead of fixed animations.
PanelWindow {
    id: dock

    required property var modelData
    screen: modelData

    readonly property int pillHeight: 62
    readonly property int pillRadius: Theme.panelRadius
    readonly property int slotMax: 56
    readonly property int padding: 12
    readonly property int separatorWidth: 13

    readonly property int slot: Math.min(slotMax,
        Math.floor(((screen ? screen.width : 1920) - 48 - 2 * padding - separatorWidth) / Math.max(1, total)))
    readonly property real zoom: slot / slotMax
    readonly property int bottomGap: 8
    readonly property int topGap: 48
    readonly property int sideGap: 36
    readonly property int sensorHeight: 4

    readonly property int travelled: pillHeight + bottomGap + 30

    anchors {
        bottom: true
    }

    readonly property int pillWidth: total === 0 ? Math.ceil(noticeEmpty.implicitWidth) + 56
        : 2 * padding + slot * total + (layout.sep ? separatorWidth : 0)
    readonly property int wantedWidth: Math.min(screen ? screen.width : 1920, Math.max(260, pillWidth + 2 * sideGap))
    property int heldWidth: 0
    implicitWidth: Math.max(wantedWidth, heldWidth)
    onWantedWidthChanged: {
        if (wantedWidth >= heldWidth)
            heldWidth = wantedWidth
        else
            shrink.restart()
    }
    Timer {
        id: shrink
        interval: 220
        onTriggered: dock.heldWidth = dock.wantedWidth
    }
    implicitHeight: topGap + pillHeight + bottomGap

    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Top
    color: "transparent"
    WlrLayershell.namespace: "quickshell-dock"
    WlrLayershell.keyboardFocus: focusedHere || dragging ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property string forced: {
        var f = Quickshell.env("LUCENT_DOCK_FORCE_WINDOWS")
        return f ? String(f) : ""
    }
    readonly property string outputName: modelData ? modelData.name : ""
    readonly property int windowsHere: NiriState.available ? NiriState.windowsOn(outputName) : 0
    readonly property bool autoHide: forced === "1" ? true
        : (forced === "0" ? false : (NiriState.available && !NiriState.overviewOpen && windowsHere > 0))
    property bool held: false
    readonly property bool menuOpenHere: ShellState.dockMenuOpen && ShellState.dockMenuScreen === outputName
    readonly property bool focusedHere: ShellState.dockFocused && ShellState.dockScreen === outputName
    property int focusedSlot: 0

    readonly property bool hoverOpenHere: ShellState.dockHoverOpen && ShellState.dockHoverScreen === outputName

    readonly property bool shelfHere: ShellState.clipboardOpen && ShellState.clipboardScreen === outputName

    property int starting: 0
    property bool peekStartup: false
    readonly property bool peeked: peekStartup || peekAmount.running
    onStartingChanged: {
        if (starting === 0) {
            delay.stop()
            peekStartup = false
        } else if (!folded) {
            peekStartup = true
        } else if (!delay.running) {
            delay.start()
        }
    }
    Timer {
        id: delay
        interval: 400
        onTriggered: dock.peekStartup = dock.starting > 0
    }
    readonly property bool display: !shelfHere && (!autoHide || held || menuOpenHere || focusedHere || hoverOpenHere || peeked
        || dragging)
    function peekStep(ms) {
        peekAmount.interval = ms
        peekAmount.restart()
    }
    Timer {
        id: peekAmount
    }
    // The model can be rebuilt between press and release, so an icon is matched
    // by desktop id, or else by label and launch command.
    function isSameApp(app, label, order, id) {
        if (id !== "" && (id === app.keyName || app.appIds.indexOf(id.toLowerCase().replace(/\.desktop$/, "")) >= 0))
            return true
        return label === app.label || (order.length > 0 && order.length === app.order.length
            && app.order.every(function (x, i) { return String(x) === String(order[i]) }))
    }
    onShelfHereChanged: {
        if (shelfHere) {
            dwellHover.stop()
            exitDelay.stop()
            held = false
        }
    }
    property real unfold: 1
    readonly property bool folded: !display && unfold <= 0.001

    function focusIndex(i) {
        if (total === 0) {
            ShellState.releaseDockFocus()
            return
        }
        var idx = (i + total) % total
        focusedSlot = idx
        var it = repeater.itemAt(idx)
        if (it) {
            it.forceActiveFocus()
            nameLabel = it.modelData.label
        }
        tipX = centerOnBase(idx)
        tipVx = 0
        tipPinned = false
    }
    function indexIn(keyName) {
        for (var i = 0; i < listData.count; i++)
            if (listData.get(i).keyName === keyName)
                return i
        return -1
    }

    function centerScreen(i) {
        var displayWidth = dock.screen ? dock.screen.width : dock.width
        return (displayWidth - dock.width) / 2 + pill.x + dock.centerOnBase(i)
    }
    function openMenuOf(i, keyboard) {
        var it = repeater.itemAt(i)
        if (!it || dragging)
            return
        dwellHover.stop()
        ShellState.closeDockHover(true)
        DockApps.menuByKeyboard = keyboard === true
        ShellState.openDockMenu(dock.outputName, it.modelData, dock.centerScreen(i))
    }

    Timer {
        id: dwellHover
        property int idx: -1
        interval: 220
        onTriggered: {
            if (idx < 0 || ShellState.dockMenuOpen)
                return
            var it = repeater.itemAt(idx)
            if (it && it.appState.total >= 1 && dock.onIcons)
                ShellState.openDockHover(dock.outputName, it.modelData, dock.centerScreen(idx))
        }
    }

    property string iconEntered: ""
    function enterIcon(i) {
        if (dragging)
            return
        var it = repeater.itemAt(i)
        iconEntered = it ? it.keyName : ""
        var hasWindows = it && it.appState.total >= 1 && !ShellState.dockMenuOpen
        if (!hasWindows) {
            dwellHover.stop()
            ShellState.closeDockHover(false)
            return
        }
        ShellState.dockHoverOnIcon()
        if (ShellState.dockHoverOpen) {
            dwellHover.stop()
            if (!ShellState.dockHoverApp || ShellState.dockHoverApp.label !== it.modelData.label
                    || ShellState.dockHoverScreen !== outputName)
                ShellState.openDockHover(dock.outputName, it.modelData, dock.centerScreen(i))
            else
                ShellState.keepDockHover()
            return
        }
        dwellHover.idx = i
        dwellHover.restart()
    }
    function quitIcon(i) {
        var it = repeater.itemAt(i)
        if (!it || it.keyName !== iconEntered)
            return
        if (dwellHover.idx === i)
            dwellHover.stop()
        ShellState.closeDockHover(false)
    }
    onFocusedHereChanged: {
        if (focusedHere) {
            Qt.callLater(function () {
                var target = DockApps.focusAsked
                DockApps.focusAsked = ""
                dock.focusIndex(target !== "" && dock.indexIn(target) >= 0 ? dock.indexIn(target) : dock.focusedSlot)
            })
        }
    }

    function move() {
        emerge.stop()
        fold.stop()
        if (reduced) {
            unfold = display ? 1 : 0
        } else if (display) {
            emerge.start()
        } else {
            fold.start()
        }
    }
    onDisplayChanged: move()
    onAutoHideChanged: {
        exitDelay.stop()

        held = autoHide && inside.hovered
    }

    SpringAnimation {
        id: emerge
        target: dock
        property: "unfold"
        to: 1
        spring: 3.2
        damping: 0.36
        mass: 1.0
        epsilon: 0.002
    }
    NumberAnimation {
        id: fold
        target: dock
        property: "unfold"
        to: 0
        duration: Theme.durMedium
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveMove
    }

    readonly property int stripNeutral: bottomGap + (pillHeight - 44) / 2

    readonly property real pointerY: inside.point.position.y
    readonly property bool onIcons: inside.hovered && pointerY < height - stripNeutral

    readonly property bool onActive: pill.over && onIcons
    onOnActiveChanged: {
        lastX = -1
        if (!onActive)
            pvx = 0
        wake()
    }

    Timer {
        id: exitDelay
        interval: 250
        onTriggered: dock.held = false
    }

    BackgroundEffect.blurRegion: Region {
        item: dock.folded ? null : Theme.blurZone(pill)
        radius: dock.pillRadius
        Region {
            item: !dock.folded && labelText.opacity > 0.02 ? Theme.blurZone(labelText) : null
            radius: labelText.cornerRadius
        }
    }

    mask: Region {
        item: dock.folded ? null : pill
        radius: dock.pillRadius
        Region {
            item: !dock.folded && labelText.opacity > 0.02 ? labelText : null
            radius: labelText.cornerRadius
        }
        Region {
            item: dock.autoHide ? sensor : null
        }
        Region {
            item: dock.autoHide && !dock.folded ? bridge : null
        }
    }

    HoverHandler {
        id: inside
        onHoveredChanged: {
            if (hovered) {
                exitDelay.stop()
                if (dock.autoHide)
                    dock.held = true
            } else if (dock.held) {
                exitDelay.restart()
            }
        }
    }
    Item {
        id: sensor
        x: pill.x - dock.sideGap
        y: dock.height - dock.sensorHeight
        width: pill.width + 2 * dock.sideGap
        height: dock.sensorHeight
    }
    Item {
        id: bridge
        x: pill.x
        y: Math.min(dock.height, pill.y + pill.height)
        width: pill.width
        height: dock.height - y
    }

    ListModel {
        id: listData
    }
    readonly property var payload: DockApps.payload
    property int total: 0
    property bool isReady: false

    property var layout: ({ x: ({}), sep: false, separatorX: 0, centers: [], keywords: [] })
    readonly property var tones: DockApps.tones
    onPayloadChanged: resync()
    onSlotChanged: arrange()
    function resync() {
        var keywords = payload.items.map(function (a) { return a.keyName })
        for (var i = listData.count - 1; i >= 0; i--)
            if (keywords.indexOf(listData.get(i).keyName) < 0)
                listData.remove(i)
        for (var k = 0; k < keywords.length; k++) {
            var from = indexIn(keywords[k])
            if (from < 0)
                listData.insert(k, { keyName: keywords[k] })
            else if (from !== k)
                listData.move(from, k, 1)
        }
        total = listData.count
        if (draggedKey !== "" && !payload.lookup[draggedKey])
            cancelDrag()
        arrange()
        if (focusedHere)
            Qt.callLater(function () {
                if (dock.focusedHere && !dockScope.activeFocus)
                    dock.focusIndex(Math.min(dock.focusedSlot, dock.total - 1))
            })
    }
    function arrange() {
        var keywords = [], nf = 0
        for (var i = 0; i < listData.count; i++) {
            var c = listData.get(i).keyName
            keywords.push(c)
            if (payload.lookup[c] && payload.lookup[c].isPinned)
                nf++
        }
        var order = keywords
        if (draggedKey !== "" && dragTarget >= 0) {
            order = keywords.filter(function (c) { return c !== draggedKey })
            if (payload.lookup[draggedKey] && payload.lookup[draggedKey].isPinned)
                nf--
            order.splice(dragTarget, 0, draggedKey)
            nf++
        }
        var sep = nf > 0 && nf < order.length
        var x = ({})
        for (var s = 0; s < order.length; s++)
            x[order[s]] = padding + slot * s + (sep && s >= nf ? separatorWidth : 0)
        layout = { x: x, sep: sep, separatorX: padding + slot * nf, keywords: keywords,
            centers: keywords.map(function (c) { return x[c] + slot / 2 }) }
    }

    property string draggedKey: ""
    property int dragTarget: -1
    property real arrivalX: 0
    property real arrivalY: 0
    property point grab
    readonly property bool dragging: draggedKey !== ""
    function beginDrag(keyName, px, py, dx, dy) {
        dwellHover.stop()
        ShellState.closeDockHover(true)
        grab = Qt.point(dx, dy)
        arrivalX = px
        arrivalY = py
        draggedKey = keyName
        dockScope.forceActiveFocus()
        dragTo(px, py)
    }
    function dragTo(px, py) {
        arrivalX = px
        arrivalY = py
        var app = payload.lookup[draggedKey]
        var d = -1

        if (app && app.pinnable && px > -24 && px < pill.width + 24 && py > -30 && py < pillHeight + 16) {
            var nf = 0
            for (var i = 0; i < payload.items.length; i++)
                if (payload.items[i].isPinned && payload.items[i].keyName !== app.keyName)
                    nf++
            if (app.isPinned || px < padding + slot * (nf + 1))
                d = Math.max(0, Math.min(nf, Math.floor((px - padding) / slot)))
        }
        if (d !== dragTarget) {
            dragTarget = d
            arrange()
        }
    }
    function endDrag(apply) {
        if (draggedKey === "")
            return
        var keyName = draggedKey, d = dragTarget
        var item = repeater.itemAt(indexIn(keyName))
        var x = item ? item.x : 0, y = item ? item.y : 0
        draggedKey = ""
        dragTarget = -1
        arrange()
        if (apply && d >= 0)
            DockApps.place(keyName, d)
        if (item)
            item.land(x, y)
        if (autoHide) {
            held = true
            if (!inside.hovered)
                exitDelay.restart()
        }
    }
    function releaseDrag() { endDrag(true) }
    function cancelDrag() { endDrag(false) }

    onFoldedChanged: ShellState.setDockAutoHide(outputName, !folded)

    readonly property var motionSpec: ({
        sigma: 62, lift: 5.5, scale: 0.10, pullX: 3.2, nearSigma: 28, dirDiv: 22,
        push: 4.0, rotMax: 2.4, k: 0.14, d: 0.77,
        pressDrop: 4.5, pressScale: 0.93, clickBounce: -2.0, clickScale: 0.06,
        tipK: 0.18, tipD: 0.78
    })
    readonly property bool reduced: Theme.reduceMotion

    readonly property bool hasGlow: !Theme.noShaders && !Theme.reduceTransparency
    property real glowX: 0
    property real glowI: 0
    readonly property bool glowRequested: (onActive && total > 0) || (focusedHere && focusedSlot >= 0 && focusedSlot < total)

    function glowTarget() {
        if (onActive)
            return Math.max(centerOnBase(0), Math.min(centerOnBase(total - 1), pill.pointerX))
        if (focusedHere && focusedSlot >= 0 && focusedSlot < total)
            return centerOnBase(focusedSlot)
        return glowX
    }

    readonly property real glowPos: !reduced ? glowX
        : (focusedHere && !onActive ? centerOnBase(focusedSlot) : centerOnBase(Math.max(0, nearby)))
    readonly property real glowStrength: reduced ? (glowRequested ? 1 : 0) : glowI
    onGlowRequestedChanged: wake()
    onFocusedSlotChanged: wake()

    property real pvx: 0
    property real lastX: -1
    property real tipX: 0
    property real tipVx: 0
    property bool tipPinned: false

    component RimBar: Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: 2
        color: "transparent"
        border.width: 1
        border.color: Theme.barRim
    }

    function centerOnBase(i) {
        var c = layout.centers[i]
        return c === undefined ? padding + slot * (i + 0.5) : c
    }

    readonly property int nearby: {
        if (!onActive)
            return -1
        var better = -1, d = 1e9
        var c = layout.centers
        for (var i = 0; i < c.length; i++) {
            var dx = Math.abs(pill.pointerX - c[i])
            if (dx < d) {
                d = dx
                better = i
            }
        }
        return better
    }
    readonly property bool labelVisible: !hoverOpenHere && !dragging
        && ((nearby >= 0 && Math.abs(pill.pointerX - centerOnBase(nearby)) < slot * 0.61)
        || (focusedHere && focusedSlot >= 0 && focusedSlot < total))

    property string nameLabel: ""
    onNearbyChanged: {
        if (nearby < 0)
            return
        Sounds.playSound("hover")
        var it = repeater.itemAt(nearby)
        if (!it)
            return
        nameLabel = it.modelData.label
        if (reduced || !tipPinned) {
            tipX = centerOnBase(nearby) + (reduced ? 0 : it.m.x)
            tipVx = 0
            tipPinned = !reduced
        }
    }

    function wake() {
        if (!reduced)
            physics.running = true
    }

    // One damped spring step: returns [value, velocity].
    function springAnim(val, vel, obj, k, d) {
        vel = (vel + (obj - val) * k) * d
        return [val + vel, vel]
    }

    function embed() {
        var f = motionSpec, over = onActive && !dragging, px = pill.pointerX
        var still = true
        var k = zoom
        for (var i = 0; i < repeater.count; i++) {
            var it = repeater.itemAt(i)
            if (!it)
                continue
            var m = it.m
            var dx = px - centerOnBase(i)
            var tx = 0, ty = 0, ts = 1, trot = 0
            if (over) {
                var w = Math.exp(-(dx * dx) / (2 * f.sigma * f.sigma * k * k))
                var near = Math.exp(-(dx * dx) / (2 * f.nearSigma * f.nearSigma * k * k))
                var far = w * (1 - near)
                var dir = Math.tanh(dx / f.dirDiv)
                tx = dir * (near * f.pullX - far * f.push) * k
                ty = -w * f.lift + (m.press ? f.pressDrop : 0)
                ts = (1 + w * f.scale) * (m.press ? f.pressScale : 1)
                trot = Math.max(-f.rotMax, Math.min(f.rotMax, w * (dir * f.rotMax * 0.55 + pvx * 0.16)))
            }
            var r
            r = springAnim(m.x, m.vx, tx, f.k, f.d); m.x = r[0]; m.vx = r[1]
            r = springAnim(m.y, m.vy, ty, f.k, f.d); m.y = r[0]; m.vy = r[1]
            r = springAnim(m.s, m.vs, ts, f.k, f.d); m.s = r[0]; m.vs = r[1]
            r = springAnim(m.rot, m.vrot, trot, f.k * 0.9, f.d); m.rot = r[0]; m.vrot = r[1]
            if (Math.abs(m.vx) > 0.004 || Math.abs(m.vy) > 0.004 || Math.abs(m.vrot) > 0.004
                    || Math.abs(m.vs) > 0.0002 || Math.abs(m.x - tx) > 0.01 || Math.abs(m.y - ty) > 0.01
                    || Math.abs(m.rot - trot) > 0.01 || Math.abs(m.s - ts) > 0.0005)
                still = false
            else {
                m.x = tx; m.y = ty; m.s = ts; m.rot = trot
                m.vx = 0; m.vy = 0; m.vs = 0; m.vrot = 0
            }
        }

        if (hasGlow) {
            var lx = glowTarget(), li = glowRequested ? 1 : 0
            if (glowI < 0.02)
                glowX = lx
            glowX += (lx - glowX) * 0.24
            glowI += (li - glowI) * 0.16
            if (Math.abs(lx - glowX) > 0.3 || Math.abs(li - glowI) > 0.004)
                still = false
            else {
                glowX = lx
                glowI = li
            }
        }

        if (labelVisible) {
            var under = nearby >= 0 ? nearby : focusedSlot
            var below = repeater.itemAt(under)
            var goal = centerOnBase(under) + (below ? below.m.x : 0)
            if (!tipPinned) {
                tipX = goal
                tipVx = 0
                tipPinned = true
            } else {
                var t = springAnim(tipX, tipVx, goal, f.tipK, f.tipD)
                tipX = t[0]
                tipVx = t[1]
            }
            if (Math.abs(tipVx) > 0.01 || Math.abs(tipX - goal) > 0.05)
                still = false
        } else {
            tipPinned = false
        }
        pvx *= 0.88
        if (Math.abs(pvx) > 0.01)
            still = false
        else
            pvx = 0
        return still
    }

    readonly property real fixedStep: 1 / 60
    property real accumulated: 0

    function step(dt) {

        accumulated += Math.max(0, dt)

        var n = Math.floor((accumulated + 0.001) / fixedStep)
        if (n > 4) {
            n = 4
            accumulated = 0
        } else {
            accumulated -= n * fixedStep
        }
        if (n === 0)
            return
        var still = true
        for (var j = 0; j < n; j++)
            still = embed()
        for (var i = 0; i < repeater.count; i++) {
            var it = repeater.itemAt(i)
            if (!it)
                continue
            it.dx = it.m.x
            it.dy = it.m.y
            it.esc = it.m.s
            it.spin = it.m.rot
        }
        if (still)
            physics.running = false
    }

    function pushDown(i, val) {
        var it = repeater.itemAt(i)
        if (it) {
            it.m.press = val
            wake()
        }
    }

    function receive(i) {
        var it = repeater.itemAt(i)
        if (!it)
            return
        if (reduced) {
            it.pointAt()
            return
        }
        it.m.vs -= 0.035
        pill.ripple(centerOnBase(i), pillHeight / 2)
        wake()
    }

    function releaseWithBounce(i) {
        var it = repeater.itemAt(i)
        if (reduced || !it)
            return
        it.m.vy += motionSpec.clickBounce
        it.m.vs += motionSpec.clickScale
        wake()
    }

    Component.onCompleted: {
        resync()
        isReady = true

        unfold = display ? 1 : 0

        if (Entrance.isActive && display) {
            emerge.stop()
            unfold = 0
            rise.start()
        }
        ShellState.setDockAutoHide(outputName, !folded)
    }
    Timer {
        id: rise
        interval: Entrance.breather + 300
        onTriggered: dock.move()
    }

    onReducedChanged: {

        move()
        physics.running = false
        for (var i = 0; i < repeater.count; i++) {
            var it = repeater.itemAt(i)
            if (!it)
                continue
            var m = it.m
            m.x = 0; m.vx = 0; m.y = 0; m.vy = 0; m.s = 1; m.vs = 0; m.rot = 0; m.vrot = 0
            it.dx = 0; it.dy = 0; it.esc = 1; it.spin = 0
        }
        pvx = 0
        tipPinned = false
    }

    // Runs only while something is still moving; see wake() and step().
    FrameAnimation {
        id: physics
        running: false
        onTriggered: dock.step(frameTime)

        onRunningChanged: dock.accumulated = 0
    }

    Connections {
        target: pill
        function onPointerXChanged() {
            if (!dock.onActive)
                return
            if (dock.lastX >= 0) {
                var raw = Math.max(-14, Math.min(14, (pill.pointerX - dock.lastX) * 0.35))
                dock.pvx = dock.pvx * 0.72 + raw * 0.28
            }
            dock.lastX = pill.pointerX
            dock.wake()
        }
    }

    Glass {
        alpha: Theme.dockOpacity
        id: pill
        x: Math.round((dock.width - width) / 2)
        y: dock.topGap + (1 - dock.unfold) * dock.travelled
        visible: !dock.folded
        width: dock.pillWidth
        Behavior on width {
            enabled: dock.isReady && !dock.reduced
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
        }
        height: dock.pillHeight
        cornerRadius: dock.pillRadius
        elevation: 2
        Accessible.role: Accessible.ToolBar
        Accessible.name: I18n.t("dock.title")

        Label {
            id: noticeEmpty
            anchors.centerIn: parent
            visible: dock.total === 0
            text: I18n.t("dock.empty")
        }

        Loader {
            active: dock.hasGlow
            anchors.fill: parent
            sourceComponent: Item {
                GlowDock {
                    centers: dock.layout.centers
                    tones: dock.layout.keywords.map(function (c) { return dock.tones[c] })
                    cornerRadius: dock.pillRadius
                    pos: dock.glowPos
                    intensity: dock.glowStrength
                }
            }
        }

        FocusScope {
            id: dockScope
            anchors.fill: parent
            focus: dock.focusedHere || dock.dragging
            Keys.onEscapePressed: {
                if (dock.dragging)
                    dock.cancelDrag()
                else
                    ShellState.releaseDockFocus()
            }

        Item {
            id: row
            anchors.fill: parent

            Rectangle {
                x: dock.layout.separatorX + Math.floor(dock.separatorWidth / 2)
                y: 16
                width: 1
                height: dock.pillHeight - 32
                color: Qt.alpha(Theme.text, 0.3)
                opacity: dock.layout.sep ? 1 : 0
                visible: opacity > 0
                Behavior on x {
                    enabled: dock.isReady && !dock.reduced
                    NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                }
                Behavior on opacity {
                    enabled: dock.isReady
                    NumberAnimation { duration: Theme.durTone }
                }
            }

            Repeater {
                id: repeater
                model: listData

                Item {
                    id: slotItem
                    required property string keyName
                    required property int index
                    readonly property var current: dock.payload.lookup[keyName]
                    property var modelData: ({ keyName: "", label: "", iconName: "", order: [], appIds: [], isPinned: false, pinnable: false })
                    onCurrentChanged: if (current) modelData = current

                    property real dropX: dock.layout.x[keyName] ?? dock.padding + dock.slot * index
                    property real detourX: 0
                    property real detourY: 0
                    readonly property bool isDragged: dock.draggedKey === keyName
                    x: isDragged ? dock.arrivalX - dock.grab.x : dropX + detourX
                    y: isDragged ? Math.max(-30, Math.min(8, dock.arrivalY - dock.grab.y)) : detourY
                    z: isDragged || detourX !== 0 || detourY !== 0 ? 2 : 0
                    Behavior on dropX {
                        enabled: dock.isReady && !dock.reduced
                        NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                    }
                    function land(px, py) {
                        if (dock.reduced)
                            return
                        detourX = px - dropX
                        detourY = py
                        landing.restart()
                    }
                    ParallelAnimation {
                        id: landing
                        NumberAnimation { target: slotItem; property: "detourX"; to: 0; duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                        NumberAnimation { target: slotItem; property: "detourY"; to: 0; duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                    }

                    NumberAnimation {
                        id: appear
                        target: slotItem
                        property: "opacity"
                        from: 0
                        to: 1
                        duration: Theme.durShort
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.curveExit
                    }
                    Component.onCompleted: {
                        if (current)
                            modelData = current
                        if (dock.isReady)
                            appear.start()
                    }
                    Component.onDestruction: {
                        if (launching)
                            dock.starting -= 1
                    }

                    property var m: ({ x: 0, vx: 0, y: 0, vy: 0, s: 1, vs: 0, rot: 0, vrot: 0, press: false })

                    width: dock.slot
                    height: dock.pillHeight
                    activeFocusOnTab: true
                    onIndexChanged: if (activeFocus) dock.focusedSlot = index

                    property real dx: 0
                    property real dy: 0
                    property real esc: 1
                    property real spin: 0
                    readonly property bool near: dock.onActive && !dock.dragging && Math.abs(pill.pointerX - dock.centerOnBase(index)) < dock.slot * 0.46

                    readonly property var appState: {
                        var _ = NiriState.windowsRevision
                        return NiriState.available
                            ? NiriState.appState(slotItem.modelData.appIds)
                            : ({ total: 0, shown: 0, minimized: 0, isFocused: false, items: [] })
                    }
                    readonly property bool isOpen: appState.total > 0
                    readonly property bool allMinimized: isOpen && appState.shown === 0

                    property bool launching: false
                    property int windowsToLaunch: 0
                    property bool hadFocus: false
                    onLaunchingChanged: {
                        if (!launching && !dock.folded)
                            dock.peekStep(600)
                        dock.starting += launching ? 1 : -1
                    }
                    onAppStateChanged: {

                        var gainsFocus = appState.isFocused && !hadFocus
                        if (NiriState.hasFocus)
                            hadFocus = appState.isFocused
                        if (!launching)
                            return
                        if (appState.total > windowsToLaunch || (windowsToLaunch > 0 && gainsFocus)) {
                            launchTimeout.stop()
                            launching = false
                        } else {
                            windowsToLaunch = appState.total
                        }
                    }
                    Timer {
                        id: launchTimeout
                        interval: slotItem.windowsToLaunch > 0 ? 2500 : 12000
                        onTriggered: slotItem.launching = false
                    }
                    Connections {
                        target: Launcher
                        function onLaunched(label, order, id) {
                            if (dock.outputName !== ShellState.activeScreen()
                                    || !dock.isSameApp(slotItem.modelData, label, order, id))
                                return
                            slotItem.windowsToLaunch = slotItem.appState.total
                            slotItem.launching = true
                            launchTimeout.restart()
                        }
                    }
                    Connections {
                        target: NiriState
                        function onIsMinimized(app, outputName) {
                            if (outputName !== dock.outputName || slotItem.modelData.appIds.indexOf(app.toLowerCase()) < 0)
                                return
                            dock.peekStep(1400)
                            arrival.restart()
                        }
                    }

                    Timer {
                        id: arrival
                        interval: 240
                        onTriggered: dock.receive(slotItem.index)
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: slotItem.modelData.label
                    Accessible.description: {
                        var parts = [slotItem.modelData.isPinned ? I18n.t("dock.pinned") : I18n.t("dock.no_pin")]
                        if (!slotItem.isOpen)
                            return parts[0] + I18n.t("dock.no_windows")

                        if (slotItem.appState.isFocused)
                            parts.push(I18n.t("dock.in_focus"))
                        else if (slotItem.allMinimized)
                            parts.push(I18n.t("dock.minimized"))
                        else
                            parts.push(I18n.t("dock.open"))
                        parts.push(slotItem.appState.total === 1 ? I18n.t("dock.one_window") : I18n.t("dock.n_windows", { n: slotItem.appState.total }))
                        if (slotItem.appState.minimized > 0 && !slotItem.allMinimized)
                            parts.push(I18n.t("dock.n_min", { n: slotItem.appState.minimized }))
                        return parts.join(", ")
                    }
                    Accessible.focusable: true
                    Accessible.onPressAction: {
                        Sounds.playSound("dock_click")
                        NiriState.launchOrFocusApp(slotItem.modelData)
                        dock.releaseWithBounce(slotItem.index)
                        ShellState.releaseDockFocus()
                    }
                    onActiveFocusChanged: {
                        if (activeFocus) {
                            dock.focusedSlot = slotItem.index
                            dock.nameLabel = slotItem.modelData.label
                            dock.tipX = dock.centerOnBase(slotItem.index)
                        }
                    }
                    Keys.onPressed: ev => {
                        var caps = ev.modifiers & Qt.ShiftModifier
                        if (caps && (ev.key === Qt.Key_Left || ev.key === Qt.Key_Right)) {
                            if (slotItem.modelData.isPinned)
                                DockApps.move(slotItem.keyName, ev.key === Qt.Key_Left ? -1 : 1)
                        } else if (ev.key === Qt.Key_Left) {
                            Sounds.playSound("hover")
                            dock.focusIndex(slotItem.index - 1)
                        } else if (ev.key === Qt.Key_Right) {
                            Sounds.playSound("hover")
                            dock.focusIndex(slotItem.index + 1)
                        } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) {
                            Sounds.playSound("dock_click")
                            NiriState.launchOrFocusApp(slotItem.modelData)
                            dock.releaseWithBounce(slotItem.index)
                            ShellState.releaseDockFocus()
                        } else if (ev.key === Qt.Key_Menu || (ev.key === Qt.Key_F10 && (ev.modifiers & Qt.ShiftModifier))) {
                            dock.openMenuOf(slotItem.index, true)
                        } else if (ev.key === Qt.Key_Escape) {
                            if (dock.dragging)
                                dock.cancelDrag()
                            else
                                ShellState.releaseDockFocus()
                        } else {
                            return
                        }
                        ev.accepted = true
                    }

                    function pointAt() {
                        poweroffVeil.restart()
                    }
                    Rectangle {
                        id: veil
                        anchors.centerIn: parent
                        width: 44 * dock.zoom
                        height: width
                        radius: 13 * dock.zoom
                        color: Theme.hover
                        opacity: 0
                        visible: opacity > 0
                        NumberAnimation on opacity {
                            id: poweroffVeil
                            running: false
                            from: 1
                            to: 0
                            duration: 480
                        }
                    }

                    Item {
                        id: iconName
                        width: 46 * dock.zoom
                        height: width
                        x: (parent.width - width) / 2 + (dock.reduced ? 0 : slotItem.dx)
                        y: (parent.height - height) / 2 + (dock.reduced ? 0 : slotItem.dy)
                        scale: slotItem.isDragged ? 1.1 : (dock.reduced ? (slotItem.near ? 1.05 : 1) : slotItem.esc)
                        rotation: dock.reduced ? 0 : slotItem.spin
                        Behavior on scale {
                            enabled: dock.reduced && !slotItem.isDragged
                            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
                        }

                        Rectangle {
                            anchors.centerIn: parent
                            width: 44 * dock.zoom
                            height: width
                            radius: 13 * dock.zoom
                            readonly property real sizeText: area.pressed ? 1
                                : (dock.reduced ? (slotItem.near ? 0.6 : 0) : Math.max(0, Math.min(1, (slotItem.esc - 1) / 0.10)))
                            color: Theme.night ? Theme.mix(Theme.aeroBlue, Theme.glowWhite, 0.5) : Theme.glowWhite
                            opacity: sizeText * (Theme.night ? 0.16 : 0.34)
                            visible: !dock.hasGlow && opacity > 0.005
                        }
                        DockIcon {
                            anchors.centerIn: parent
                            width: 40 * dock.zoom
                            height: width
                            source: slotItem.modelData.iconName
                            label: slotItem.modelData.label
                            opacity: slotItem.allMinimized ? 0.55 : 1
                            Behavior on opacity {
                                enabled: !dock.reduced
                                NumberAnimation { duration: 140 }
                            }
                        }
                        FocusRing {
                            display: slotItem.activeFocus && dock.focusedHere
                            cornerRadius: 13 * dock.zoom
                            slack: 1
                        }
                    }

                    Row {
                        id: indicator
                        x: Math.round((parent.width - width) / 2 + (dock.reduced ? 0 : slotItem.dx * 0.5))
                        y: dock.pillHeight - 6
                        spacing: 3
                        visible: slotItem.isOpen && !glow.visible
                        opacity: slotItem.allMinimized ? 0.6 : 1
                        Behavior on opacity {
                            enabled: !dock.reduced
                            NumberAnimation { duration: Theme.durTone }
                        }
                        Repeater {
                            model: slotItem.appState.total >= 2 ? 2 : 1
                            Rectangle {
                                width: slotItem.appState.total >= 2 ? 9 : 14
                                height: 3
                                radius: 1
                                color: slotItem.appState.isFocused ? Theme.barActive : Theme.barRest
                                Behavior on color {
                                    enabled: !dock.reduced
                                    ColorAnimation { duration: Theme.durTone }
                                }
                                RimBar {}
                            }
                        }
                    }

                    Item {
                        id: glow
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: dock.pillHeight - 8
                        width: 24
                        height: 6
                        opacity: slotItem.launching ? 1 : 0
                        visible: opacity > 0.01
                        Behavior on opacity {
                            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                        }
                        Rectangle {
                            id: barBreathes
                            y: 1
                            width: parent.width
                            height: 4
                            radius: 2
                            color: Theme.barActive
                            property real heartbeat: 1
                            opacity: dock.reduced ? 1 : heartbeat
                            RimBar {}
                            SequentialAnimation on heartbeat {
                                running: slotItem.launching && !dock.reduced
                                loops: Animation.Infinite
                                NumberAnimation { from: 0.35; to: 1; duration: 450; easing.type: Easing.InOutSine }
                                NumberAnimation { from: 1; to: 0.35; duration: 450; easing.type: Easing.InOutSine }
                            }
                        }
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                        cursorShape: slotItem.isDragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                        property point origin
                        property bool didDrag: false
                        onEntered: dock.enterIcon(slotItem.index)

                        onPressed: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                dock.openMenuOf(slotItem.index)
                                mouse.accepted = true
                                return
                            }
                            dwellHover.stop()
                            didDrag = false
                            origin = mapToItem(pill, mouse.x, mouse.y)
                            dock.pushDown(slotItem.index, true)
                        }
                        onPositionChanged: mouse => {
                            if (!(pressedButtons & Qt.LeftButton))
                                return
                            var p = mapToItem(pill, mouse.x, mouse.y)
                            if (!didDrag && Math.hypot(p.x - origin.x, p.y - origin.y) > 8) {
                                didDrag = true
                                dock.pushDown(slotItem.index, false)
                                dock.beginDrag(slotItem.keyName, p.x, p.y, origin.x - slotItem.x, origin.y - slotItem.y)
                            } else if (slotItem.isDragged) {
                                dock.dragTo(p.x, p.y)
                            }
                        }
                        onReleased: {
                            dock.pushDown(slotItem.index, false)
                            if (slotItem.isDragged)
                                dock.releaseDrag()
                        }
                        onCanceled: {
                            dock.pushDown(slotItem.index, false)
                            if (slotItem.isDragged)
                                dock.cancelDrag()
                        }
                        onExited: {
                            dock.pushDown(slotItem.index, false)
                            dock.quitIcon(slotItem.index)
                        }

                        property real spinWheel: 0
                        property real lastStep: 0
                        property real lastClick: 0
                        onWheel: wheel => {
                            spinWheel += wheel.angleDelta.y
                            var nowTime = Date.now()
                            if (Math.abs(spinWheel) < 120 || nowTime - lastStep < 150)
                                return
                            lastStep = nowTime
                            NiriState.cycleApp(slotItem.modelData.appIds, spinWheel > 0 ? -1 : 1)
                            spinWheel = 0
                        }
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton || didDrag)
                                return

                            if (mouse.button === Qt.LeftButton && slotItem.appState.total <= 1) {
                                var nowTime = Date.now()
                                if (nowTime - lastClick < 400)
                                    return
                                lastClick = nowTime
                            }

                            if (mouse.button === Qt.LeftButton && slotItem.appState.total >= 2) {
                                dwellHover.stop()
                                ShellState.openDockHover(dock.outputName, slotItem.modelData, dock.centerScreen(slotItem.index))
                            } else {
                                ShellState.closeDockHover(true)
                            }
                            ShellState.releaseDockFocus()
                            Sounds.playSound("dock_click")
                            if (mouse.button === Qt.MiddleButton)
                                Launcher.open(slotItem.modelData.order, "", slotItem.modelData.label, slotItem.keyName)
                            else
                                NiriState.launchOrFocusApp(slotItem.modelData)
                            dock.releaseWithBounce(slotItem.index)
                        }
                    }
                }
            }
        }
        }
    }

    Glass {
        alpha: Theme.dockOpacity
        id: labelText
        x: Math.max(4, Math.min(dock.width - width - 4, pill.x + dock.tipX - width / 2))
        y: pill.y - 14 - height
        width: captionText.implicitWidth + 20
        height: 26
        cornerRadius: Theme.capsule(height)
        elevation: 3
        revive: false
        opacity: dock.labelVisible ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Text {
            id: captionText
            anchors.centerIn: parent
            text: dock.nameLabel
            color: Theme.text
            font.family: Paths.fontName
            font.pixelSize: Theme.letter(12)
            font.bold: true
        }
    }
}
