// SPDX-License-Identifier: GPL-3.0-or-later
// Search for applications, files, sums, settings and emojis.

import QtQuick
import Quickshell

Popup {
    id: win

    keyName: "spotlight"
    fastKeyboard: true
    spaceNames: "quickshell-spotlight"
    blurRadius: Theme.panelRadius
    blurTarget: glass

    readonly property int boxWidth: 430
    readonly property int padding: 14
    readonly property int rowHeight: 34

    readonly property real elevationScreen: screen ? screen.height : height
    readonly property real yGolden: Math.max(0, Math.round(elevationScreen * 0.21) - (elevationScreen - height))

    property string request: ""
    readonly property bool isEmpty: request.trim() === ""
    readonly property bool shortcutMode: request.indexOf("?") === 0
    readonly property bool emojiMode: request.indexOf(":") === 0
    readonly property int listHeight: 392
    property point pointer: Qt.point(-1, -1)
    property int sel: 0

    property bool byKeyboard: false
    onRequestChanged: {
        sel = 0
        byKeyboard = false
    }

    readonly property var repeatedApps: ["lucent-mode", "lucent-mode-auto"]
    readonly property var apps: {
        var items = []
        var everything = DesktopEntries.applications.values
        for (var i = 0; i < everything.length; i++) {
            if (!everything[i].noDisplay && repeatedApps.indexOf(everything[i].id) < 0)
                items.push(everything[i])
        }
        return items
    }

    readonly property var actionList: [
        { label: I18n.t("cc.settings"), meta: "", iconName: Paths.iconSettings, internal: "settings",
            keywords: "settings preferences options ajustes preferencias configuracion opciones" },
        { label: I18n.t("sp.mode_day"), meta: "", iconName: "weather-clear", keywords: "day light theme mode aero sky glow dia claro tema modo cielo",
            order: [Paths.lucentMode, "day"] },
        { label: I18n.t("sp.mode_night"), meta: "", iconName: "weather-clear-night", keywords: "night dark theme mode aqua abyss noche oscuro tema modo",
            order: [Paths.lucentMode, "night"] },
        { label: I18n.t("sp.mode_auto"), meta: "", iconName: "preferences-desktop-theme", keywords: "auto automatic theme mode clock hour automatico tema modo hora",
            order: [Paths.lucentMode, "auto"] },
        { label: I18n.t("settings.projector"), meta: "Meta+P", iconName: "video-display",
            keywords: "displays screens projector monitor mirror duplicate extend external second laptop hdmi pantallas proyector duplicar extender externa segunda", internal: "displays" },
        { label: I18n.t("sp.color"), meta: "", iconName: "color-picker", keywords: "color picker pick eyedropper hex cuentagotas pipeta selector",
            order: [Paths.lucentColor] },
        { label: I18n.t("sp.lock"), meta: "Meta+L", iconName: "system-lock-screen", keywords: "lock screen session bloquear bloqueo pantalla sesion",
            order: [Paths.lock] },
        { label: I18n.t("settings.reduce_transparency"), meta: Theme.reduceTransparency ? I18n.t("status.on_f") : I18n.t("status.off_f"),
            iconName: "preferences-desktop-accessibility", internal: "transparency",
            keywords: "reduce transparency glass opaque solid blur accessibility contrast reducir transparencia cristal opaco desenfoque accesibilidad contraste" },
        { label: I18n.t("settings.animations"), meta: Theme.noWindowAnimations ? I18n.t("status.off_many") : I18n.t("status.on_many"),
            iconName: "preferences-desktop-effects", internal: "animations",
            keywords: "window animations effects motion open close animaciones ventanas efectos movimiento abrir cerrar" },
        { label: I18n.t("sp.emojis"), meta: "Meta+.", iconName: "face-smile",
            keywords: "emoji emojis symbols arrows emoticonos simbolos caritas flechas", internal: "emojis" },
        { label: I18n.t("settings.cheatsheet"), meta: "Meta+?", iconName: "preferences-desktop-keyboard-shortcut",
            keywords: "keyboard shortcuts hotkeys cheatsheet keys help teclado atajos teclas ayuda", internal: "shortcuts" }
    ]

    function normalize(t) {
        var s = String(t || "").toLowerCase()
        try {
            s = s.normalize("NFD").replace(/[̀-ͯ]/g, "")
        } catch (e) {
        }
        return s
    }

    function score(text, q) {
        var t = normalize(text)
        if (t === "" || q === "")
            return 0
        if (t === q)
            return 100
        if (t.indexOf(q) === 0)
            return 80
        if (t.indexOf(" " + q) >= 0 || t.indexOf("-" + q) >= 0 || t.indexOf("." + q) >= 0)
            return 60
        if (t.indexOf(q) >= 0)
            return 40

        if (q.length < 2)
            return 0
        for (var start = 0; start < t.length; start++) {
            if (t[start] !== q[0] || (start > 0 && " -._/(".indexOf(t[start - 1]) < 0))
                continue
            var k = 1, j = start + 1
            for (; j < t.length && k < q.length && j - start < 2 * q.length; j++) {
                if (t[j] === q[k])
                    k++
            }
            if (k === q.length)
                return 10 + Math.round(10 * q.length / t.length)
        }
        return 0
    }

    function compute(expr) {
        var s = String(expr).replace(/,/g, ".")
        if (s.length > 120 || !/^[0-9+\-*/().\s]+$/.test(s) || !/[0-9]/.test(s) || !/[+\-*/]/.test(s))
            return null
        var tokens = s.match(/\d+(\.\d+)?|\.\d+|[+\-*/()]/g)
        if (!tokens || tokens.join("") !== s.replace(/\s+/g, ""))
            return null
        var pos = 0, prof = 0
        function factor() {
            if (++prof > 64)
                throw "depth"
            var t = tokens[pos]
            var v
            if (t === "+" || t === "-") {
                pos++
                v = factor()
                v = t === "-" ? -v : v
            } else if (t === "(") {
                pos++
                v = add()
                if (tokens[pos] !== ")")
                    throw "paren"
                pos++
            } else if (t !== undefined && /^[0-9.]/.test(t)) {
                pos++
                v = parseFloat(t)
            } else {
                throw "syntax"
            }
            prof--
            return v
        }
        function product() {
            var v = factor()
            while (tokens[pos] === "*" || tokens[pos] === "/") {
                var op = tokens[pos++]
                var d = factor()
                v = op === "*" ? v * d : v / d
            }
            return v
        }
        function add() {
            var v = product()
            while (tokens[pos] === "+" || tokens[pos] === "-") {
                var op = tokens[pos++]
                var d = product()
                v = op === "+" ? v + d : v - d
            }
            return v
        }
        try {
            var r = add()
            if (pos !== tokens.length || !isFinite(r))
                return null
            return String(Math.round(r * 1e10) / 1e10)
        } catch (e) {
            return null
        }
    }

    function iconName(label) {
        if (!label)
            return Quickshell.iconPath("application-x-executable", true)
        if (String(label).indexOf("/") === 0)
            return "file://" + label
        return Quickshell.iconPath(label, "application-x-executable")
    }

    readonly property var main: {
        var q = request
        if (q.trim() === "" || emojiMode)
            return []
        var items = []
        if (q.indexOf("?") === 0) {
            var qa = normalize(q.slice(1).trim())
            for (var a = 0; a < Shortcuts.items.length; a++) {
                var p = qa === "" ? 1 : Math.max(score(Shortcuts.items[a].heading, qa), score(Shortcuts.items[a].combo, qa),
                        score(Shortcuts.items[a].keywords, qa))
                if (p > 0)
                    items.push({ kindName: "comboCaps", label: Shortcuts.items[a].heading, meta: Shortcuts.items[a].combo, dots: p, order: a })
            }
            items.sort((x, y) => y.dots - x.dots || x.order - y.order)
            return items
        }
        var calc = compute(q)
        if (calc !== null)
            items.push({ kindName: "calc", label: "= " + calc, val: calc, meta: I18n.t("sp.enter_backup"), dots: 1000 })
        var qn = normalize(q.trim())
        var others = []
        for (var i = 0; i < apps.length; i++) {
            var e = apps[i]
            var pts = Math.max(score(AppNames.of(e), qn), score(e.name, qn), 0.8 * score(e.genericName, qn),
                0.7 * score((e.keywords || []).join(" "), qn), 0.6 * score(e.id, qn))
            // The default applications wear the same icon as in Start and the dock.
            var role = DefaultApps.all.find(a => a.id === e.id)
            if (pts > 0)
                others.push({ kindName: "app", label: AppNames.of(e), meta: e.genericName || "", iconName: iconName(role ? role.iconName : e.icon),
                    entry: e, dots: pts })
        }
        for (var j = 0; j < actionList.length; j++) {
            var c = actionList[j]
            var pc = Math.max(score(c.label, qn), 0.9 * score(c.keywords, qn))
            if (pc > 0)
                others.push({ kindName: "action", label: c.label, meta: c.meta, iconName: iconName(c.iconName), order: c.order,
                    internal: c.internal || "", dots: pc })
        }
        others.sort((x, y) => y.dots - x.dots || x.label.localeCompare(y.label))
        return items.concat(others.slice(0, 7))
    }
    FinderFiles {
        id: finder
        normalize: win.normalize
        request: win.isEmpty || win.shortcutMode || win.emojiMode || win.compute(win.request) !== null
            || win.request.replace(/\s+/g, "").length < 2 ? "" : win.request.trim()
    }
    readonly property var results: main.concat(finder.results.map(a => ({
        kindName: "file", label: a.label.replace(/[\n\r\t]+/g, " "), meta: a.dirName.replace(/[\n\r\t]+/g, " "),
        type: a.kindName, iconName: iconName(a.iconName), path: a.path
    }))).concat(finder.hidden > 0 ? [{
        kindName: "more", label: finder.hidden === 1 ? I18n.t("sp.one_file") : I18n.t("sp.more_files", { n: finder.hidden }), meta: ""
    }] : [])
    readonly property var selected: results[sel] || null
    readonly property int numOptions: isEmpty ? ShellState.mainApps.length : results.length

    function launchMain(i) {
        var app = ShellState.mainApps[i]
        if (!app)
            return
        Sounds.playSound("dock_click")
        ShellState.closeSpotlight(true)
        Launcher.open(app.order, "", app.label)
    }
    function menuPin(i, x, y) {
        var app = isEmpty ? ShellState.mainApps[i] : null
        var r = isEmpty ? null : results[i]
        if (!(app || (r && r.kindName === "app")))
            return
        var px = x, py = y
        if (px === undefined || py === undefined) {
            var it = isEmpty ? channelRepeater.itemAt(i) : items.itemAtIndex(i)
            if (it) {
                var pt = it.mapToItem(null, isEmpty ? it.width / 2 : Math.min(it.width * 0.65, 260), it.height)
                px = pt.x
                py = pt.y
                if (!isEmpty) {
                    var topLeft = items.mapToItem(null, 0, 0).y
                    py = Math.max(topLeft, Math.min(topLeft + items.height, py))
                }
            } else {
                px = glass.x + glass.width / 2
                py = glass.y + 60
            }
        }
        var offsetY = win.screen ? Math.max(0, win.screen.height - win.height) : 0
        DockApps.menuOf(app ? app.label : String(r.entry.id), ShellState.spotlightScreen, px, py + offsetY)
    }
    function enable(i) {
        if (isEmpty) {
            launchMain(i)
            return
        }
        var r = results[i]
        if (!r)
            return
        if (r.kindName === "more") {

            finder.widen()
        } else if (r.kindName === "file") {
            ShellState.closeSpotlight()
            Launcher.open([Paths.search, "open", "--", r.path], "", r.label)
        } else if (r.kindName === "action" && r.internal === "settings") {
            ShellState.openSettings("")
        } else if (r.kindName === "action" && r.internal === "emojis") {
            field.text = ":"
        } else if (r.kindName === "app") {
            Sounds.playSound("dock_click")
            ShellState.closeSpotlight(true)
            Launcher.openEntry(r.entry)
        } else if (r.kindName === "action" && r.internal === "shortcuts") {

            ShellState.openShortcuts(ShellState.spotlightScreen)
        } else if (r.kindName === "action" && r.internal === "transparency") {
            ShellState.closeSpotlight()
            Theme.setReduceTransparency(!Theme.reduceTransparency)
        } else if (r.kindName === "action" && r.internal === "animations") {
            ShellState.closeSpotlight()
            Theme.setWindowAnimations(Theme.noWindowAnimations)
        } else if (r.kindName === "action" && r.internal === "displays") {
            ShellState.openScreens(ShellState.spotlightScreen)
        } else if (r.kindName === "action") {
            ShellState.closeSpotlight()
            Launcher.open(r.order, "", r.label)
        } else if (r.kindName === "calc") {
            Launcher.open([Paths.wlCopy, "--", r.val])
            ShellState.closeSpotlight()
            ShellState.displayCopied(r.val, false)
        } else {
            ShellState.closeSpotlight()
        }
    }

    function showInFolder(i) {
        var r = results[i]
        if (!r || r.kindName !== "file")
            return
        ShellState.closeSpotlight()
        Launcher.open(DefaultApps.reveal(r.path), "", DefaultApps.files.label)
    }
    function copyEmoji(char) {
        Launcher.open([Paths.wlCopy, "--", char])
        ShellState.closeSpotlight()
        ShellState.displayCopied(char, true)
    }
    function move(d) {
        if (numOptions === 0)
            return
        byKeyboard = true
        sel = Math.max(0, Math.min(numOptions - 1, sel + d))
    }

    function restore() {
        field.text = ShellState.spotlightRequest
        field.cursorPosition = field.text.length
        sel = 0
        byKeyboard = false
        field.forceActiveFocus()
    }
    onAboutToOpen: restore()
    Connections {
        target: ShellState
        function onSpotlightRequestsChanged() {
            win.restore()
        }
    }

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: win.boxWidth
        x: Math.round((win.width - width) / 2)

        y: win.yGolden - (1 - win.appearance) * Theme.shiftKeyboard
        opacity: Math.max(0, Math.min(1, win.appearance))
        transformOrigin: Item.Top
        scale: 1
        height: content.implicitHeight + 10 + 12
        Behavior on height {
            enabled: win.motion && win.appearance >= 1
            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onPressed: field.forceActiveFocus()
        }

        Column {
            id: content
            x: win.padding
            y: 10
            width: parent.width - 2 * win.padding

            Item {
                width: parent.width
                height: 36

                Item {
                    id: magnifier
                    x: 4
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    Rectangle {
                        x: 0
                        y: 0
                        width: 13
                        height: 13
                        radius: 6.5
                        color: "transparent"
                        border.width: 2
                        border.color: Theme.dimmed
                    }
                    Rectangle {
                        x: 11
                        y: 10
                        width: 2.2
                        height: 7.5
                        radius: 1.1
                        rotation: -45
                        transformOrigin: Item.Top
                        color: Theme.dimmed
                    }
                }
                TextInput {
                    id: field
                    anchors.left: magnifier.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 4
                    anchors.verticalCenter: parent.verticalCenter
                    focus: true
                    color: Theme.text
                    selectionColor: Theme.aeroBlue
                    selectedTextColor: Theme.textOnAccent
                    selectByMouse: true
                    clip: true
                    font.family: Paths.fontName
                    font.pixelSize: Theme.letter(18)
                    font.weight: Font.DemiBold
                    Accessible.role: Accessible.EditableText
                    Accessible.name: I18n.t("sp.voice_field")
                    Accessible.description: win.isEmpty
                        ? I18n.t("sp.voice_writes")
                        : (win.emojiMode ? I18n.t("sp.voice_emojis")
                        : (win.results.length === 1 ? I18n.t("sp.one_result") : I18n.t("sp.n_results", { n: win.results.length })))
                    Accessible.focusable: true
                    onTextChanged: win.request = text

                    Keys.onPressed: ev => {
                        var emojis = win.emojiMode ? chargerEmojis.item : null
                        if (ev.key === Qt.Key_Escape) {
                            ShellState.closeSpotlight()
                        } else if ((ev.key === Qt.Key_Menu || (ev.key === Qt.Key_F10 && (ev.modifiers & Qt.ShiftModifier))) && !emojis) {
                            win.menuPin(win.sel)
                            ev.accepted = true
                        } else if (emojis && (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter)) {
                            emojis.choose(emojis.sel)
                        } else if (emojis && (ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab)) {
                            emojis.move(1, 0)
                        } else if (emojis && (ev.key === Qt.Key_Left || ev.key === Qt.Key_Backtab)) {
                            emojis.move(-1, 0)
                        } else if (emojis && ev.key === Qt.Key_Down) {
                            emojis.move(0, 1)
                        } else if (emojis && ev.key === Qt.Key_Up) {
                            emojis.move(0, -1)
                        } else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) {
                            if ((ev.modifiers & (Qt.ControlModifier | Qt.ShiftModifier))
                                    && win.selected && win.selected.kindName === "file")
                                win.showInFolder(win.sel)
                            else
                                win.enable(win.sel)
                        } else if (ev.key === Qt.Key_Down || ev.key === Qt.Key_Tab) {
                            win.move(win.isEmpty ? 3 : 1)
                        } else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab) {
                            win.move(win.isEmpty ? -3 : -1)
                        } else if (win.isEmpty && ev.key === Qt.Key_Right) {
                            win.move(1)
                        } else if (win.isEmpty && ev.key === Qt.Key_Left) {
                            win.move(-1)
                        } else {
                            return
                        }
                        ev.accepted = true
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width
                        visible: field.text === ""
                        color: Theme.dimmed
                        font.pixelSize: Theme.letter(18)
                        font.weight: Font.Normal
                        text: I18n.t("action.search")
                    }
                }
            }
            Divider { above: 2; below: 8 }

            Column {
                visible: win.isEmpty
                width: parent.width
                spacing: 6

                Grid {
                    id: lattice
                    columns: 3
                    spacing: 6
                    width: parent.width
                    Accessible.role: Accessible.List
                    Accessible.name: I18n.t("sp.main")

                    Repeater {
                        id: channelRepeater
                        model: ShellState.mainApps

                        Item {
                            id: canal
                            required property var modelData
                            required property int index
                            readonly property bool hasFocused: win.isEmpty && win.sel === index
                            width: (lattice.width - 2 * lattice.spacing) / 3
                            height: 48
                            Accessible.role: Accessible.Button
                            Accessible.name: canal.modelData.label
                            Accessible.description: I18n.t("action.open_name", { name: canal.modelData.label })
                            Accessible.focused: canal.hasFocused
                            Accessible.onPressAction: win.launchMain(canal.index)

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -3
                                radius: Theme.cardRadius + 3
                                color: Theme.shine
                                opacity: canal.hasFocused ? 0.42 : 0
                                visible: opacity > 0.01
                                Behavior on opacity {
                                    enabled: win.motion
                                    NumberAnimation { duration: 160 }
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                radius: Theme.cardRadius
                                color: canal.hasFocused ? Theme.accentSoft : "transparent"
                                border.width: canal.hasFocused ? 1 : 0
                                border.color: Qt.alpha(Theme.aeroBlue, 0.7)
                                Behavior on color {
                                    enabled: win.motion
                                    ColorAnimation { duration: 140 }
                                }
                            }
                            Item {
                                id: faceIcon
                                width: parent.width
                                height: parent.height

                                y: !win.motion ? 0 : (channelArea.pressed ? 1.5 : (canal.hasFocused ? -2 : 0))
                                scale: channelArea.pressed && win.motion ? 0.95 : 1
                                Behavior on y {
                                    enabled: win.motion
                                    NumberAnimation { duration: 140; easing.type: Easing.OutBack; easing.overshoot: 1.6 }
                                }
                                Behavior on scale {
                                    enabled: win.motion
                                    NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
                                }
                                Image {
                                    id: iconChannel
                                    x: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 28
                                    height: 28
                                    sourceSize: Qt.size(56, 56)
                                    source: DefaultApps.iconUrl(canal.modelData.iconName)
                                    fillMode: Image.PreserveAspectFit
                                    smooth: true
                                    mipmap: true
                                    asynchronous: true
                                }
                                Label {
                                    x: iconChannel.x + iconChannel.width + 8
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - x - 8
                                    font.pixelSize: Theme.letter(12)
                                    text: canal.modelData.short || canal.modelData.label
                                }
                            }
                            MouseArea {
                                id: channelArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: {
                                    if (win.sel !== canal.index)
                                        Sounds.playSound("hover")
                                    win.sel = canal.index
                                }
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                onClicked: ev => {
                                    if (ev.button === Qt.RightButton) {
                                        var p = channelArea.mapToItem(null, ev.x, ev.y)
                                        win.menuPin(canal.index, p.x, p.y)
                                    } else {
                                        win.launchMain(canal.index)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Label {
                visible: !win.isEmpty && win.shortcutMode
                x: 2
                height: 20
                kindName: "eyebrow"
                text: I18n.t("start.shortcuts")
            }
            Label {
                visible: !win.isEmpty && !win.emojiMode && win.results.length === 0
                x: 9
                height: win.rowHeight
                verticalAlignment: Text.AlignVCenter
                width: parent.width - 18
                font.pixelSize: Theme.letter(12)
                font.weight: Font.Normal
                color: Theme.text
                text: win.shortcutMode ? I18n.t("sp.no_shortcuts")
                    : (finder.searching ? I18n.t("sp.searching") : I18n.t("settings.no_results"))
            }

            Loader {
                id: chargerEmojis
                width: parent.width
                active: win.emojiMode
                visible: active
                sourceComponent: EmojiGrid {
                    request: win.request.slice(1)
                    normalize: win.normalize
                    onSelected: char => win.copyEmoji(char)
                }
            }
            ListView {
                id: items
                visible: !win.isEmpty && win.results.length > 0
                width: parent.width
                height: visible ? Math.min(contentHeight, win.listHeight) : 0
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Elastic { id: listElastic; view: items }
                model: win.isEmpty ? [] : win.results
                currentIndex: win.sel
                highlightFollowsCurrentItem: false
                onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)

                onModelChanged: Qt.callLater(() => items.positionViewAtIndex(win.sel, ListView.Contain))
                Accessible.role: Accessible.List
                Accessible.name: win.shortcutMode ? I18n.t("settings.cheatsheet") : I18n.t("sp.results")

                delegate: Item {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool chosen: win.sel === index
                    readonly property bool isCalculation: modelData.kindName === "calc"
                    readonly property bool isFile: modelData.kindName === "file"

                    readonly property int headerHeight: isFile && index === win.main.length ? 24 : 0
                    width: items.width
                    height: headerHeight + (isCalculation ? 46 : (isFile ? 44 : win.rowHeight))
                    Accessible.role: isCalculation ? Accessible.Button : Accessible.ListItem
                    Accessible.name: isCalculation
                        ? I18n.t("sp.computation", { val: row.modelData.label })
                        : row.modelData.label
                    Accessible.description: isCalculation
                        ? I18n.t("sp.copy_computation")
                        : (isFile ? I18n.t("sp.class_en", { type: I18n.phrase(row.modelData.type), dirName: row.modelData.meta })
                            + ". " + I18n.t("sp.keycaps_file") : (row.modelData.meta || ""))
                    Accessible.selected: row.chosen
                    Accessible.onPressAction: win.enable(row.index)

                    Label {
                        visible: row.headerHeight > 0
                        x: 4
                        y: 6
                        font.pixelSize: Theme.letter(12)
                        font.weight: Font.Bold
                        color: Theme.text
                        text: I18n.t("clip.files")
                    }
                    Rectangle {
                        y: row.headerHeight
                        width: parent.width
                        height: parent.height - y
                        radius: Theme.cardRadius
                        color: row.chosen ? Theme.accentSoft : (rowArea.containsMouse ? Theme.hoverSoft : "transparent")

                        border.width: row.chosen && win.byKeyboard ? 1 : 0
                        border.color: Theme.indicator
                        Behavior on color {
                            enabled: win.motion
                            ColorAnimation { duration: 120 }
                        }

                        Image {
                            id: iconRow
                            visible: !!row.modelData.iconName
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            width: 22
                            height: 22
                            sourceSize: Qt.size(44, 44)
                            source: row.modelData.iconName || ""
                            fillMode: Image.PreserveAspectFit
                            smooth: true

                            asynchronous: String(source).indexOf("image://") !== 0
                        }
                        Label {
                            visible: !row.isFile
                            x: iconRow.visible || row.modelData.kindName === "more" ? 40 : 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.max(0, (row.modelData.kindName === "comboCaps" ? keycapsShortcut.x : metaRow.x) - x - 10)
                            kindName: row.isCalculation ? "hero" : "body"
                            mono: row.isCalculation
                            text: row.modelData.label
                        }
                        Label {
                            id: metaRow
                            visible: !row.isFile && row.modelData.kindName !== "comboCaps"
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.min(implicitWidth, 170)
                            horizontalAlignment: Text.AlignRight
                            kindName: "meta"

                            color: row.chosen ? Theme.text : Theme.dimmed
                            text: row.isFile ? "" : (row.modelData.meta || "")
                        }
                        Row {
                            id: keycapsShortcut
                            visible: row.modelData.kindName === "comboCaps"
                            anchors.right: parent.right
                            anchors.rightMargin: 10
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Repeater {
                                model: row.modelData.kindName === "comboCaps" ? String(row.modelData.meta || "").split("+") : []
                                KeycapGel {
                                    required property string modelData
                                    label: modelData
                                }
                            }
                        }

                        Column {
                            visible: row.isFile
                            x: 40
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - x - 40
                            Label {
                                width: parent.width
                                elide: Text.ElideMiddle
                                text: row.isFile ? row.modelData.label : ""
                            }
                            Label {
                                width: parent.width
                                elide: Text.ElideMiddle
                                font.pixelSize: Theme.letter(12)
                                font.weight: Font.Normal
                                text: row.isFile ? row.modelData.meta : ""
                            }
                        }
                    }
                    MouseArea {
                        id: rowArea
                        anchors.fill: parent
                        anchors.topMargin: row.headerHeight
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor

                        onPositionChanged: ev => {
                            var p = rowArea.mapToItem(null, ev.x, ev.y)
                            if (win.pointer.x >= 0 && Math.abs(p.x - win.pointer.x) + Math.abs(p.y - win.pointer.y) >= 1) {
                                win.byKeyboard = false
                                win.sel = row.index
                            }
                            win.pointer = p
                        }
                        onClicked: ev => {
                            if (ev.button === Qt.RightButton && row.isFile)
                                win.showInFolder(row.index)
                            else if (ev.button === Qt.RightButton) {
                                var p = rowArea.mapToItem(null, ev.x, ev.y)
                                win.menuPin(row.index, p.x, p.y)
                            }
                            else if (ev.button === Qt.LeftButton)
                                win.enable(row.index)
                        }
                    }

                    Rectangle {
                        id: folderButton
                        visible: row.isFile && (row.chosen || rowArea.containsMouse || folderArea.containsMouse)
                        anchors.right: parent.right
                        anchors.rightMargin: 6
                        y: row.headerHeight + (parent.height - row.headerHeight - height) / 2
                        width: 28
                        height: 28
                        radius: Theme.capsule(height)
                        color: folderArea.pressed ? Theme.pressed : (folderArea.containsMouse ? Theme.hover : "transparent")
                        Accessible.role: Accessible.Button
                        Accessible.name: I18n.t("sp.in_folder")
                        Accessible.onPressAction: win.showInFolder(row.index)
                        IcoFolder {
                            anchors.centerIn: parent
                        }
                        MouseArea {
                            id: folderArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: win.showInFolder(row.index)
                        }
                        Tooltip {
                            goal: folderButton
                            isHovered: folderButton.visible && (folderArea.containsMouse || row.chosen)
                            label: I18n.t("sp.in_folder_shortcut")
                        }
                    }
                }
            }
        }
    }
}
