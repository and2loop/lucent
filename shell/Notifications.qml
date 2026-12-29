// SPDX-License-Identifier: GPL-3.0-or-later
// Notification server and the cards that appear in the corner.

import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

Scope {
    id: root

    readonly property int maxVisible: 4
    readonly property int maxTotal: 20

    function hidden() {
        var v = server.trackedNotifications.values
        return v.slice(0, Math.max(0, v.length - maxVisible))
    }
    function trimQueue() {
        var leftover = server.trackedNotifications.values.length - maxTotal
        if (leftover <= 0)
            return
        var o = hidden()
        var outside = []
        for (var i = 0; i < o.length && outside.length < leftover; i++)
            if (o[i].urgency !== NotificationUrgency.Critical)
                outside.push(o[i])
        for (i = 0; i < o.length && outside.length < leftover; i++)
            if (outside.indexOf(o[i]) < 0)
                outside.push(o[i])
        for (i = 0; i < outside.length; i++)
            outside[i].expire()
    }
    Connections {
        target: ShellState
        function onEmptyQueue() {
            var o = root.hidden()
            for (var i = 0; i < o.length; i++)
                o[i].dismiss()
        }
    }

    function isDisplayOffer(n) {
        return n.appName === "Displays" && Array.from(n.actions).some(a => a.identifier === "choose")
    }
    Connections {
        target: ShellState
        function onScreensOpenChanged() {
            if (!ShellState.screensOpen)
                return
            var v = Array.from(server.trackedNotifications.values)
            for (var i = 0; i < v.length; i++)
                if (root.isDisplayOffer(v[i]))
                    v[i].dismiss()
        }
    }

    // Popups already on screen leave when a cast starts; they stay in the history.
    Connections {
        target: ShellState
        function onCastsMuteNotificationsChanged() {
            if (!ShellState.castsMuteNotifications)
                return
            var v = Array.from(server.trackedNotifications.values)
            for (var i = 0; i < v.length; i++)
                if (v[i].urgency !== NotificationUrgency.Critical)
                    v[i].expire()
        }
    }

    ListModel { id: items }
    property int _seq: 0
    property int outgoing: 0

    Timer {
        id: discardSaver
        interval: 420
    }
    function _resync() {
        var v = Array.from(server.trackedNotifications.values)
        var i, e
        for (i = items.count - 1; i >= 0; i--) {
            e = items.get(i)
            if (!e.exiting && (!e.noticeMsg || v.indexOf(e.noticeMsg) < 0))
                items.setProperty(i, "exiting", true)
        }
        for (var j = 0; j < v.length; j++) {
            var isPresent = false
            for (i = 0; i < items.count && !isPresent; i++)
                isPresent = !items.get(i).exiting && items.get(i).noticeMsg === v[j]
            if (!isPresent)
                items.insert(0, { rowId: ++root._seq, noticeMsg: v[j], exiting: false, range: 0 })
        }
        _number()
    }
    function _number() {
        var r = 0, s = 0
        for (var i = 0; i < items.count; i++) {
            if (items.get(i).exiting)
                s++
            else
                items.setProperty(i, "range", r++)
        }
        outgoing = s
    }

    function _dropById(rowId) {
        for (var i = 0; i < items.count; i++) {
            if (items.get(i).rowId === rowId) {
                items.remove(i)
                discardSaver.restart()
                break
            }
        }
        _number()
    }
    Connections {
        target: server.trackedNotifications
        function onValuesChanged() {
            root._resync()
        }
    }
    Component.onCompleted: _resync()

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        persistenceSupported: false
        onNotification: n => {

            if (n.appName === "niri" && n.summary === "Screenshot captured")
                return

            var keyName = ShellState.annotateNotification(n)
            if (keyName >= 0) {
                var update = () => ShellState.updateNotification(keyName, n)
                n.summaryChanged.connect(update)
                n.bodyChanged.connect(update)
            }
            var critical = n.urgency === NotificationUrgency.Critical

            if (ShellState.doNotDisturb && !critical)
                return
            n.tracked = true
            if (ShellState.screensOpen && root.isDisplayOffer(n)) {
                Qt.callLater(() => n.dismiss())
                return
            }
            root.trimQueue()
            var h = n.hints || {}
            if (!h["suppress-sound"])
                Sounds.playSound("notif")
        }
    }

    readonly property int overflow: server.trackedNotifications.values.length

    property bool keyboardRequested: false
    onOverflowChanged: if (overflow === 0) keyboardRequested = false

    function focusPopups() {
        if (keyboardRequested)
            keyboardRequested = false
        else if (overflow > 0)
            keyboardRequested = true
    }
    readonly property int queued: Math.max(0, overflow - maxVisible)

    function screenName() {
        var label = ShellState.activeScreen()
        var items = Quickshell.screens
        for (var i = 0; i < items.length; i++) {
            if (items[i].name === label)
                return items[i]
        }
        return items.length > 0 ? items[0] : null
    }

    property bool rebuilding: false
    Connections {
        target: Quickshell
        function onScreensChanged() {
            for (var i = items.count - 1; i >= 0; i--) {
                if (items.get(i).exiting)
                    items.remove(i)
            }
            root._number()
            root.rebuilding = true
            Qt.callLater(function () { root.rebuilding = false })
        }
    }

    LazyLoader {
        active: items.count > 0 && !root.rebuilding

        PanelWindow {
            id: win

            screen: root.screenName()
            anchors {
                top: true
                right: true
            }

            margins.right: ShellState.rightGap(win.screen ? win.screen.name : "")
            readonly property int marginLeft: 48
            readonly property int bottomGap: 60
            implicitWidth: 320 + marginLeft + 8

            property real stackHeight: 0
            function measure() {
                if (root.outgoing === 0 || stack.height > stackHeight)
                    stackHeight = stack.height
            }
            Connections {
                target: root
                function onOutgoingChanged() {
                    win.measure()
                }
            }
            implicitHeight: Math.max(1, stackHeight + 8 + (root.queued > 0 ? more.height + 8 : 0) + bottomGap)
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            color: "transparent"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-notifications"
            WlrLayershell.keyboardFocus: root.keyboardRequested ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            property int activeCard: 0
            Connections {
                target: root
                function onKeyboardRequestedChanged() {
                    if (root.keyboardRequested) {
                        win.activeCard = 0
                        Qt.callLater(() => win.moveCard(0))
                    }
                }
            }

            function gap(range) {
                for (var i = 0; i < repeater.count; i++) {
                    var it = repeater.itemAt(i)
                    if (it && !it.exiting && it.range === range)
                        return it
                }
                return null
            }
            function moveCard(delta) {
                var shown = Math.min(root.overflow, root.maxVisible)
                if (shown <= 0)
                    return
                activeCard = Math.max(0, Math.min(shown - 1, activeCard + delta))
                var it = gap(activeCard)
                if (it && it.visible)
                    it.card.focusOn()
            }

            readonly property int shapeCount: 6
            property int version: 0
            Repeater {
                id: shapes
                model: win.shapeCount
                Item {
                    required property int index
                    readonly property var de: {
                        void win.version
                        var n = 0
                        var i, it
                        for (i = 0; i < repeater.count; i++) {
                            it = repeater.itemAt(i)
                            if (it && it.visible && !it.exiting && n++ === index)
                                return it
                        }
                        for (i = 0; i < repeater.count; i++) {
                            it = repeater.itemAt(i)
                            if (it && it.visible && it.exiting && n++ === index)
                                return it
                        }
                        return null
                    }
                    readonly property bool isValid: de !== null && de.card.presence > 0.5
                    readonly property bool clickable: isValid && !de.exiting
                    x: isValid ? stack.x + de.card.glass.x : 0
                    y: isValid ? stack.y + de.y : 0
                    width: isValid ? de.card.width : 0
                    height: isValid ? de.card.height : 0
                }
            }
            function shape(i) {
                var it = shapes.count > i ? shapes.itemAt(i) : null
                return it && it.isValid ? it : null
            }
            function clickShape(i) {
                var it = shapes.count > i ? shapes.itemAt(i) : null
                return it && it.clickable ? it : null
            }

            BackgroundEffect.blurRegion: Region {
                Region { item: Theme.blurZone(win.shape(0)); radius: Theme.menuRadius }
                Region { item: Theme.blurZone(win.shape(1)); radius: Theme.menuRadius }
                Region { item: Theme.blurZone(win.shape(2)); radius: Theme.menuRadius }
                Region { item: Theme.blurZone(win.shape(3)); radius: Theme.menuRadius }
                Region { item: Theme.blurZone(win.shape(4)); radius: Theme.menuRadius }
                Region { item: Theme.blurZone(win.shape(5)); radius: Theme.menuRadius }
                Region { item: root.queued > 0 ? Theme.blurZone(more) : null; radius: more.height / 2 }
            }
            mask: Region {
                Region { item: win.clickShape(0); radius: Theme.menuRadius }
                Region { item: win.clickShape(1); radius: Theme.menuRadius }
                Region { item: win.clickShape(2); radius: Theme.menuRadius }
                Region { item: win.clickShape(3); radius: Theme.menuRadius }
                Region { item: win.clickShape(4); radius: Theme.menuRadius }
                Region { item: win.clickShape(5); radius: Theme.menuRadius }
                Region { item: root.queued > 0 ? more : null; radius: more.height / 2 }
            }

            FocusScope {
                id: scope
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: root.keyboardRequested = false

                Column {
                    id: stack
                    x: win.marginLeft
                    y: Theme.bar === "edge" ? 7 : 8
                    width: 320
                    onHeightChanged: {
                        win.measure()
                        win.version++
                    }
                    Repeater {
                        id: repeater
                        model: items
                        onCountChanged: {
                            win.version++

                            if (root.keyboardRequested && root.overflow > 0) {
                                win.activeCard = Math.min(win.activeCard, Math.min(root.overflow, root.maxVisible) - 1)
                                Qt.callLater(() => win.moveCard(0))
                            }
                        }

                        delegate: Item {
                            id: gap
                            required property int rowId
                            required property var noticeMsg
                            required property bool exiting
                            required property int range
                            required property int index
                            readonly property alias card: cardItem
                            property real isClosed: 0
                            property bool _exitStarted: false

                            visible: range < root.maxVisible
                            onVisibleChanged: win.version++
                            width: 320
                            height: visible ? (cardItem.height + 8) * (1 - isClosed) : 0
                            function quit() {
                                if (_exitStarted)
                                    return
                                _exitStarted = true
                                win.version++
                                var outgoingId = gap.rowId
                                if (!visible) {
                                    Qt.callLater(() => root._dropById(outgoingId))
                                    return
                                }
                                cardItem.enabled = false
                                discardSaver.restart()

                                if (root.keyboardRequested && root.overflow > 0)
                                    Qt.callLater(win.moveCard, 0)
                                quitAnimation.start()
                            }
                            onExitingChanged: if (exiting) quit()
                            Component.onCompleted: if (exiting) quit()
                            SequentialAnimation {
                                id: quitAnimation
                                ParallelAnimation {
                                    NumberAnimation { target: cardItem; property: "outputName"; to: 1; duration: Theme.reduceMotion ? 0 : Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                                    NumberAnimation { target: gap; property: "isClosed"; to: 1; duration: Theme.reduceMotion ? 0 : Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveMove }
                                }
                                ScriptAction { script: root._dropById(gap.rowId) }
                            }
                            CardNotification {
                                id: cardItem
                                notification: gap.noticeMsg
                                noClicks: root.outgoing > 0 || discardSaver.running
                                isHidden: !gap.visible
                                onPreviousRequested: win.moveCard(-1)
                                onNextRequested: win.moveCard(1)
                                onReleaseFocus: root.keyboardRequested = false
                            }
                        }
                    }
                }

                Glass {
                    alpha: Theme.menuOpacity
                    id: more
                    visible: root.queued > 0
                    elevation: 3
                    cornerRadius: height / 2
                    revive: false
                    anchors.right: stack.right
                    y: stack.y + stack.height
                    width: moreLabel.implicitWidth + 24
                    height: 26
                    Accessible.role: Accessible.Button
                    Accessible.name: root.queued === 1 ? I18n.t("notif.one_queue") : I18n.t("notif.n_queue", { n: root.queued })
                    Accessible.description: I18n.t("notif.opens_history")
                    Accessible.onPressAction: ShellState.pressCalendar(win.screen ? win.screen.name : "")
                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: moreArea.pressed ? Theme.pressed : (moreArea.containsMouse ? Theme.hoverSoft : "transparent")
                    }
                    Label {
                        id: moreLabel
                        anchors.centerIn: parent
                        kindName: "meta"
                        font.weight: Font.Bold
                        color: Theme.text
                        text: "+" + I18n.t("notif.more", { n: root.queued })
                    }
                    MouseArea {
                        id: moreArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.pressCalendar(win.screen ? win.screen.name : "")
                    }
                }
            }
        }
    }
}
