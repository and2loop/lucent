// SPDX-License-Identifier: GPL-3.0-or-later
// Clipboard history: search, filters, pinned entries and undo.

pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Io

Popup {
    id: win

    keyName: "clipboard"
    fastKeyboard: true
    spaceNames: "quickshell-clipboard"
    blurRadius: Theme.panelRadius
    modeExclusion: ExclusionMode.Ignore
    blurTarget: glass

    readonly property int shelfWidth: Math.min(win.width - 48, 1180)
    readonly property int shelfHeight: 236
    readonly property int bottomGap: 12
    readonly property int padding: 14

    readonly property color faint: Theme.night ? Theme.dimmed : Qt.alpha(Theme.text, 0.86)

    property var pinned: []
    property var recent: []
    property real nowTime: 0
    property bool loaded: false
    property string request: ""
    property string filterBy: "whole"
    property bool confirming: false
    property int sel: 0
    property bool reloadPending: false
    property var pointerPrevious: null

    readonly property var filterNames: ({ whole: I18n.t("clip.all"), pinned: I18n.t("clip.pinned"), text: I18n.t("clip.text"), link: I18n.t("clip.links"),
                                            code: I18n.t("clip.code"), picture: I18n.t("clip.pictures"), file: I18n.t("clip.files"), color: I18n.t("clip.palettes") })

    readonly property var everything: {
        var outside = erased
        var byId = Object.create(null), set = Object.create(null), items = []
        pinned.forEach(f => byId[f.id] = f)
        recent.forEach(r => {
            var f = r.isPinnedEntry ? byId[r.pinId] : undefined
            if (f && !set[f.id]) {
                set[f.id] = true
                items.push(Object.assign({}, f, { wasPinned: true, backup: r.id }))
            } else if (!f) {
                items.push(Object.assign({}, r, { wasPinned: false, backup: r.id }))
            }
        })
        return items.concat(pinned.filter(f => !set[f.id]).map(f => Object.assign({}, f, { wasPinned: true })))
            .filter(it => !outside[cardKey(it)])
    }

    property var erased: ({})
    property var unpinning: Object.create(null)
    property var exiting: ({})
    property var byKey: ({})
    property real lastErased: 0
    readonly property bool hasBubble: !Theme.noShaders && !Theme.reduceTransparency

    readonly property int exitDuration: Theme.reduceMotion ? 140 : Theme.durLong
    readonly property string chosenKey: shown[sel] ? cardKey(shown[sel]) : ""

    function cardKey(it) {
        return it.backup !== undefined ? "c" + it.backup : "f" + it.id
    }
    function moves(x) {
        x = Math.max(0, Math.min(1, x))
        return x < 0.5 ? 8 * x * x * x * x : 1 - Math.pow(-2 * x + 2, 4) / 2
    }

    function resync() {
        var lookup = Object.create(null), want = [], repositioned = false
        shown.forEach(it => {
            var k = cardKey(it)
            lookup[k] = it
            want.push(k)
        })
        for (var x in exiting)
            lookup[x] = byKey[x]
        for (var i = strip.count - 1; i >= 0; i--) {
            var k = strip.get(i).keyName
            if (want.indexOf(k) < 0 && exiting[k] === undefined)
                strip.remove(i)
        }
        byKey = lookup
        var j = 0
        for (var n = 0; n < want.length; n++) {
            while (j < strip.count && exiting[strip.get(j).keyName] !== undefined)
                j++
            if (j >= strip.count || strip.get(j).keyName !== want[n]) {
                var m = -1
                for (var h = j + 1; h < strip.count && m < 0; h++)
                    if (strip.get(h).keyName === want[n])
                        m = h
                if (m >= 0)
                    strip.move(m, j, 1)
                else
                    strip.insert(j, { keyName: want[n] })
                repositioned = true
            }
            j++
        }
        return repositioned
    }
    onShownChanged: if (resync()) items.positionViewAtBeginning()
    function forgetOutputs() {
        exiting = ({})
        resync()
    }
    onFilterByChanged: forgetOutputs()
    onRequestChanged: forgetOutputs()
    property var follow: null
    readonly property var tallies: {
        var c = { whole: everything.length, pinned: 0, text: 0, link: 0, code: 0, picture: 0, file: 0, color: 0 }
        for (var i = 0; i < everything.length; i++) {
            if (everything[i].wasPinned)
                c.pinned++
            c[everything[i].type]++
        }
        return c
    }
    readonly property var filters: ["whole", "pinned", "text", "link", "code", "picture", "file", "color"]
        .filter(f => f === "whole" || tallies[f] > 0)
    readonly property var shown: {
        var q = normalize(request).trim()
        var items = everything.filter(it => (filterBy === "whole" || (filterBy === "pinned" ? it.wasPinned : it.type === filterBy))
            && (q === "" || normalize(it.view + " " + it.text + " " + filterNames[it.type]).indexOf(q) >= 0))

        if (filterBy === "pinned") {
            var order = pinned.map(f => f.id)
            items.sort((a, b) => order.indexOf(a.id) - order.indexOf(b.id))
        }
        return items
    }
    readonly property bool hasRecent: everything.length > tallies.pinned

    function normalize(t) {
        var s = String(t || "").toLowerCase()
        try {
            s = s.normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        } catch (e) {
        }
        return s
    }
    function load(text) {
        try {
            var o = JSON.parse(text)
            pinned = o.pinned || []
            recent = o.recent || []
        } catch (e) {
            pinned = []
            recent = []
        }
        nowTime = Date.now() / 1000
        loaded = true
        if (filters.indexOf(filterBy) < 0)
            filterBy = "whole"

        if (!ShellState.clipboardBusy && !reloadPending) {
            unpinning = Object.create(null)
            if (Object.keys(erased).length > 0)
                erased = ({})
        }
        sel = Math.max(0, Math.min(sel, shown.length - 1))
        if (follow) {
            var i = shown.findIndex(it => (it.backup !== undefined && it.backup === follow.backup)
                || (it.wasPinned && follow.wasPinned && it.id === follow.id))
            if (i >= 0)
                sel = i
            follow = null
        }
        Qt.callLater(ensureVisible)
    }
    function refreshAll() {
        if (listReader.running)
            reloadPending = true
        else
            listReader.running = true
    }
    function actionName(args) {
        ShellState.enqueueClipboard(args)
    }
    function paste(it) {
        if (!it)
            return
        Sounds.playSound("dock_click")
        var args = it.wasPinned ? ["paste-pinned", String(it.id)] : ["paste", String(it.id)]
        ShellState.closeClipboard(true)

        Launcher.open([Paths.lucentClipboard].concat(args), "", I18n.t("clipboard.title"))
    }
    function toggleFixed(it) {
        if (!it || it.kindName !== "text" || ShellState.clipboardBusy || unpinning[String(it.id)])
            return
        confirming = false
        follow = it
        actionName([it.wasPinned ? "unpin" : "pin", String(it.id)])
    }
    function removeRequested(it) {
        if (!it)
            return
        confirming = false
        var k = cardKey(it)
        if (erased[k])
            return

        if (it.wasPinned && it.backup !== undefined) {
            var pinId = String(it.id)
            if (unpinning[pinId])
                return
            unpinning[pinId] = true
            follow = it
            actionName(["unpin", pinId])
            return
        }
        actionName([it.wasPinned ? "unpin" : "remove", String(it.id)])
        lastErased = Date.now()
        if (hasBubble) {
            var s = Object.assign({}, exiting)
            s[k] = Date.now()
            exiting = s
        }
        var b = Object.assign({}, erased)
        b[k] = true
        erased = b
        sel = Math.max(0, Math.min(sel, shown.length - 1))
        Qt.callLater(ensureVisible)
    }

    function hasOutputs() {
        return Object.keys(exiting).length > 0
    }
    function removeFinished() {
        var remain = ({}), outside = []
        for (var k in exiting) {
            if (Date.now() - exiting[k] < exitDuration)
                remain[k] = exiting[k]
            else
                outside.push(k)
        }
        if (outside.length === 0)
            return
        exiting = remain
        resync()
    }
    function cleanup() {
        if (!hasRecent)
            return
        if (!confirming) {
            confirming = true
            return
        }
        confirming = false
        Sounds.playSound("toggle")
        sel = 0
        actionName(["clear"])
    }
    function ensureVisible() {
        for (var i = 0; i < strip.count; i++)
            if (strip.get(i).keyName === chosenKey) {
                items.positionViewAtIndex(i, ListView.Contain)
                return
            }
    }
    function move(d) {
        confirming = false
        if (shown.length === 0)
            return
        sel = Math.max(0, Math.min(shown.length - 1, sel + d))
        ensureVisible()
    }
    function setFilter(f) {
        confirming = false
        filterBy = f
        sel = 0
        items.positionViewAtBeginning()
    }
    function cycleFilter(d) {
        var i = filters.indexOf(filterBy)
        setFilter(filters[(i + d + filters.length) % filters.length])
    }

    function note(i, x, y) {
        var before = pointerPrevious
        pointerPrevious = Qt.point(x, y)
        if (before !== null && (Math.abs(before.x - x) > 0.5 || Math.abs(before.y - y) > 0.5) && sel !== i) {
            sel = i
            confirming = false
        }
    }
    function focusSearch() {
        field.forceActiveFocus()
    }

    onAboutToOpen: {
        confirming = false
        follow = null
        erased = ({})
        unpinning = Object.create(null)
        exiting = ({})
        pointerPrevious = null
        field.text = ""
        filterBy = "whole"
        sel = 0
        field.forceActiveFocus()
        refreshAll()
    }
    onAboutToClose: {
        confirming = false
    }

    ListModel {
        id: strip
    }
    Timer {
        interval: 30
        repeat: true
        running: Object.keys(win.exiting).length > 0
        onTriggered: win.removeFinished()
    }

    Process {
        id: listReader
        command: [Paths.lucentClipboard, "list"]
        stdout: StdioCollector {
            onStreamFinished: win.load(text)
        }
        onRunningChanged: {
            if (!running && win.reloadPending) {
                win.reloadPending = false
                listReader.running = true
            }
        }
    }
    Connections {
        target: ShellState
        function onClipboardActionEnded() {
            win.refreshAll()
        }
    }

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: win.shelfWidth
        height: win.shelfHeight
        x: Math.round((win.width - width) / 2)
        y: win.height - win.bottomGap - height + (1 - win.appearance) * Theme.shiftPopup
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.Bottom
        scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.appearance))
        Accessible.role: Accessible.Pane
        Accessible.name: I18n.t("clip.history")

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: {
                win.confirming = false
                win.focusSearch()
            }
        }

        Item {
            id: control
            x: win.padding
            y: 12
            width: parent.width - 2 * win.padding
            height: 34

            readonly property real gap: 10

            readonly property real free: width - heading.width - counter.width - clearButton.width - 4 * gap
            readonly property real filtersWidth: {
                var total = 0
                for (var i = 0; i < filterRepeater.count; i++) {
                    var c = filterRepeater.itemAt(i)
                    if (c)
                        total += c.fullWidth + 2
                }
                return total
            }

            readonly property bool compact: free - filtersWidth < 160

            Row {
                id: heading
                height: parent.height
                spacing: 8
                IcoClipboard {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    font.pixelSize: Theme.letter(15)
                    font.weight: Font.Bold
                    text: I18n.t("clipboard.title")
                }
            }

            Rectangle {
                id: finder
                x: heading.width + control.gap
                width: Math.max(150, Math.min(260, control.free - filtersRow.width))
                height: 34
                radius: Theme.capsule(height)
                color: Theme.tooltip
                border.width: 1
                border.color: field.activeFocus ? Theme.indicator : Theme.glassEdge
                Accessible.role: Accessible.EditableText
                Accessible.name: I18n.t("clip.search")
                TextInput {
                    id: field
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    focus: true
                    clip: true
                    color: Theme.text
                    selectionColor: Theme.aeroBlue
                    selectedTextColor: Theme.textOnAccent
                    selectByMouse: true
                    font.family: Paths.fontName
                    font.pixelSize: Theme.letter(14)
                    font.weight: Font.DemiBold
                    onTextChanged: {
                        win.request = text
                        win.sel = 0
                        win.confirming = false
                        items.positionViewAtBeginning()
                    }
                    Keys.onPressed: ev => {
                        if (ev.key === Qt.Key_Shift || ev.key === Qt.Key_Control || ev.key === Qt.Key_Alt || ev.key === Qt.Key_Meta)
                            return
                        var it = win.shown[win.sel]
                        var ctrl = ev.modifiers & Qt.ControlModifier
                        var caps = ev.modifiers & Qt.ShiftModifier
                        if (ev.key === Qt.Key_Escape) {
                            if (win.confirming)
                                win.confirming = false
                            else
                                ShellState.closeClipboard()
                        } else if (ev.key === Qt.Key_Delete && ctrl && caps) {
                            win.cleanup()
                        } else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Down) {
                            win.move(1)
                        } else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Up) {
                            win.move(-1)
                        } else if (ev.key === Qt.Key_PageDown) {
                            win.move(6)
                        } else if (ev.key === Qt.Key_PageUp) {
                            win.move(-6)
                        } else if (ev.key === Qt.Key_Tab && !caps) {
                            win.cycleFilter(1)
                        } else if (ev.key === Qt.Key_Backtab || ev.key === Qt.Key_Tab) {
                            win.cycleFilter(-1)
                        } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                            win.paste(it)
                        } else if (ev.key === Qt.Key_Delete && text === "") {

                            if (!ev.isAutoRepeat || !ShellState.clipboardBusy)
                                win.removeRequested(it)
                        } else if (ev.key === Qt.Key_P && ctrl) {
                            win.toggleFixed(it)
                        } else {
                            win.confirming = false
                            return
                        }
                        ev.accepted = true
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        visible: field.text === ""
                        font.pixelSize: Theme.letter(14)
                        font.weight: Font.Normal
                        color: win.faint
                        text: I18n.t("action.search")
                    }
                }
            }

            Row {
                id: filtersRow
                visible: win.loaded
                x: finder.x + finder.width + control.gap
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                Accessible.role: Accessible.PageTabList
                Accessible.name: I18n.t("clip.filter")
                Repeater {
                    id: filterRepeater
                    model: win.filters
                    Rectangle {
                        id: chip
                        required property string modelData
                        readonly property bool selected: win.filterBy === modelData
                        readonly property bool hasName: !control.compact || selected || modelData === "whole"
                        readonly property bool hasIcon: modelData !== "whole"
                        readonly property real fullWidth: (hasIcon ? 18 : 0) + label.implicitWidth + 4 + number.implicitWidth + 14
                        width: contentChip.width + 14
                        height: 26
                        radius: 13
                        color: selected ? "transparent" : (chipArea.containsMouse ? Theme.hoverSoft : Theme.tilePane)
                        border.width: selected ? 0 : 1
                        border.color: Theme.tileBorder
                        readonly property color ink: selected ? Theme.textOnAccent : Theme.text
                        Relief {
                            anchors.fill: parent
                            radius: parent.radius
                            isOn: true
                            visible: chip.selected
                        }
                        Accessible.role: Accessible.PageTab
                        Accessible.name: win.filterNames[modelData] + ", " + win.tallies[modelData]
                        Accessible.selected: selected
                        Accessible.onPressAction: win.setFilter(chip.modelData)
                        Row {
                            id: contentChip
                            anchors.centerIn: parent
                            spacing: 4
                            IcoKind {
                                visible: chip.hasIcon
                                anchors.verticalCenter: parent.verticalCenter
                                kindName: chip.modelData
                                color: chip.ink
                            }
                            Label {
                                id: label
                                visible: chip.hasName
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: Theme.letter(12)
                                color: chip.ink
                                text: win.filterNames[chip.modelData]
                            }
                            Label {
                                id: number
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: Theme.letter(12)
                                color: chip.selected ? Theme.textOnAccent : win.faint
                                text: win.tallies[chip.modelData]
                            }
                        }
                        MouseArea {
                            id: chipArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                win.setFilter(chip.modelData)
                                win.focusSearch()
                            }
                        }
                        Tooltip {
                            goal: chip
                            isHovered: chipArea.containsMouse && !chip.hasName
                            label: win.filterNames[chip.modelData]
                        }
                    }
                }
            }

            TextMetrics {
                id: measureTally
                font: counter.font
                text: I18n.t("clip.n_of", { n: win.everything.length, total: win.everything.length })
            }
            Label {
                id: counter
                visible: win.loaded
                anchors.right: clearButton.left
                anchors.rightMargin: control.gap
                anchors.verticalCenter: parent.verticalCenter
                width: Math.ceil(measureTally.advanceWidth) + 2
                horizontalAlignment: Text.AlignRight
                font.pixelSize: Theme.letter(12)
                font.weight: Font.Normal
                color: win.faint
                text: win.request === "" ? "" : I18n.t("clip.n_of", { n: win.shown.length, total: win.everything.length })
            }

            Rectangle {
                id: clearButton
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 80
                height: 26
                radius: height / 2
                enabled: win.hasRecent
                opacity: enabled ? 1 : 0.5
                color: win.confirming ? Qt.alpha(Theme.coral, clearArea.pressed ? 0.34 : 0.22)
                    : (clearArea.pressed ? Theme.pressed : (clearArea.containsMouse ? Theme.hover : Theme.tooltip))
                border.width: 1
                border.color: win.confirming ? Theme.coral : Theme.tileBorder
                Accessible.role: Accessible.Button
                Accessible.name: win.confirming ? I18n.t("clip.confirm_empty") : I18n.t("clip.empty_history")
                Accessible.description: I18n.t("clip.empty_desc")
                Accessible.onPressAction: win.cleanup()
                Behavior on color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: 120 }
                }
                Label {
                    anchors.centerIn: parent
                    font.pixelSize: Theme.letter(12)
                    font.weight: Font.Bold
                    color: win.confirming ? Theme.coralText : Theme.text
                    text: win.confirming ? I18n.t("clipboard.confirm") : I18n.t("clipboard.clear")
                }
                MouseArea {
                    id: clearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: Sounds.playSound("hover")
                    onClicked: {
                        win.cleanup()
                        win.focusSearch()
                    }
                }
                Tooltip {
                    goal: clearButton
                    isHovered: clearArea.containsMouse && clearButton.enabled
                    label: win.confirming ? I18n.t("clipboard.pinned_remain") : I18n.t("clip.shortcut_empty")
                }
            }
        }

        ListView {
            id: items
            x: win.padding
            y: 60
            width: parent.width - 2 * win.padding
            height: 156
            orientation: ListView.Horizontal
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Elastic { id: listElastic; view: items; horizontal: true }
            model: strip
            currentIndex: -1

            rightMargin: -10
            delegate: Item {
                id: slot
                required property string keyName
                required property int index
                readonly property var item: win.byKey[keyName]
                readonly property bool isLeaving: win.exiting[keyName] !== undefined
                property real t: 0
                readonly property real isClosed: !isLeaving ? 0
                    : (Theme.reduceMotion ? (t >= 140 ? 1 : 0) : win.moves((t - Theme.durShort) / (Theme.durLong - Theme.durShort)))
                width: 182 * (1 - isClosed)
                height: 156
                z: isLeaving ? 0 : 1
                NumberAnimation {
                    id: outputName
                    target: slot
                    property: "t"
                    to: win.exitDuration
                }
                function leave() {
                    if (!isLeaving) {
                        t = 0
                        return
                    }
                    outputName.from = Math.max(0, Math.min(win.exitDuration, Date.now() - win.exiting[keyName]))
                    outputName.duration = Math.max(1, win.exitDuration - outputName.from)
                    outputName.restart()
                }
                onIsLeavingChanged: leave()
                Component.onCompleted: leave()

                CardClipboard {
                    id: cardItem
                    enabled: !slot.isLeaving
                    visible: !slot.isLeaving || slot.t < Theme.durLong
                    opacity: slot.isLeaving && Theme.reduceMotion ? Math.max(0, 1 - slot.t / 140) : 1
                    item: slot.item || ({ view: "", text: "" })
                    chosen: !slot.isLeaving && slot.keyName === win.chosenKey
                    nowTime: win.nowTime
                    function pos() {
                        return win.shown.findIndex(it => win.cardKey(it) === slot.keyName)
                    }
                    onPressed: {
                        if (win.hasOutputs())
                            return
                        win.sel = pos()
                        win.paste(slot.item)
                    }
                    onToggleFixed: {
                        if (win.hasOutputs())
                            return
                        win.sel = pos()
                        win.toggleFixed(slot.item)
                        win.focusSearch()
                    }
                    onRemoveRequested: {

                        if (Date.now() - win.lastErased < 400)
                            return
                        win.sel = pos()
                        win.removeRequested(slot.item)
                        win.focusSearch()
                    }
                    onPointer: (px, py) => win.note(pos(), px, py)
                }
                Loader {
                    active: slot.isLeaving && win.hasBubble && !Theme.reduceMotion
                    sourceComponent: Item {
                        BubbleClipboard {
                            parent: layerBubbles
                            card: cardItem
                            t: slot.t
                        }
                    }
                }
            }
        }

        MouseArea {
            anchors.fill: items
            acceptedButtons: Qt.NoButton
            onWheel: ev => {
                var px = ev.pixelDelta.x !== 0 ? ev.pixelDelta.x : ev.pixelDelta.y
                var d = px !== 0 ? px : (ev.angleDelta.x !== 0 ? ev.angleDelta.x : ev.angleDelta.y) / 120 * 182
                var cap = items.originX + Math.max(0, items.contentWidth - items.width)
                listElastic.pushAside(d)
                items.contentX = Math.max(items.originX, Math.min(cap, items.contentX - d))
            }
        }

        Rectangle {
            visible: items.visibleArea.widthRatio < 1 && win.shown.length > 0
            x: items.x
            y: items.y + items.height + 6
            width: items.width
            height: 4
            radius: 2
            color: Theme.tooltip
            Accessible.ignored: true
            Rectangle {
                x: Math.max(0, Math.min(parent.width - width, items.visibleArea.xPosition * parent.width))
                width: Math.max(32, items.visibleArea.widthRatio * parent.width)
                height: parent.height
                radius: 2
                color: Theme.controlBorder
            }
        }

        Label {
            visible: win.loaded && win.shown.length === 0 && strip.count === 0
            x: items.x
            y: items.y
            width: items.width
            height: items.height
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            wrapMode: Text.WordWrap
            font.pixelSize: Theme.letter(13)
            font.weight: Font.Normal
            color: win.faint
            text: win.everything.length === 0 ? I18n.t("clip.empty")
                : I18n.t("clip.no_hits", { q: win.request || win.filterNames[win.filterBy] })
        }
    }

    Item {
        id: layerBubbles
        anchors.fill: parent
    }
}
