// SPDX-License-Identifier: GPL-3.0-or-later
// Calendar, notes with reminders, weather and notification history.

import QtQuick
import QtQuick.Shapes
import Quickshell

Popup {
    id: win

    keyName: "calendar"
    spaceNames: "quickshell-calendar"
    blurRadius: Theme.panelRadius
    blurTarget: glass
    originButton: ShellState.barButton("calendar", ShellState.calendarScreen)

    readonly property int boxWidth: 288
    readonly property int topGap: 8

    readonly property real maxHeight: Math.max(320, focusRoot.height - topGap - 16)

    readonly property var months: [I18n.t("month.1"), I18n.t("month.2"), I18n.t("month.3"), I18n.t("month.4"), I18n.t("month.5"), I18n.t("month.6"), I18n.t("month.7"),
        I18n.t("month.8"), I18n.t("month.9"), I18n.t("month.10"), I18n.t("month.11"), I18n.t("month.12")]
    readonly property var weekDays: [I18n.t("day.0"), I18n.t("day.1"), I18n.t("day.2"), I18n.t("day.3"), I18n.t("day.4"), I18n.t("day.5"), I18n.t("day.6")]
    readonly property var shortDays: [I18n.t("dayc.0"), I18n.t("dayc.1"), I18n.t("dayc.2"), I18n.t("dayc.3"), I18n.t("dayc.4"), I18n.t("dayc.5"), I18n.t("dayc.6")]
    readonly property int firstDay: Theme.weekStart === "sunday" ? 0 : 1
    readonly property var letters: {
        var week = I18n.language === "es" ? ["D", "L", "M", "X", "J", "V", "S"] : ["S", "M", "T", "W", "T", "F", "S"]
        return week.slice(firstDay).concat(week.slice(0, firstDay))
    }

    function noon(d) {
        return new Date(d.getFullYear(), d.getMonth(), d.getDate(), 12)
    }
    function sameDay(a, b) {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
    }

    property date nowTime: new Date()
    property date selection: noon(new Date())
    property int year: selection.getFullYear()
    property int month: selection.getMonth()
    readonly property bool selectedIsToday: sameDay(selection, nowTime)
    readonly property string selectedKey: Weather.keyName(selection)
    readonly property string selectedDateLong: weekDays[selection.getDay()] + ", "
        + I18n.t("cal.date", { n: selection.getDate(), month: midSentence(months[selection.getMonth()]) })

    function midSentence(month) {
        return I18n.language === "es" ? month.toLowerCase() : month
    }

    property bool selectorOpen: false
    property bool weekOpen: false
    property bool historyFolded: true

    Wheel {
        id: wheelMonth
    }
    function choose(f) {
        selection = noon(f)
    }
    function moveByDays(n) {
        choose(new Date(selection.getFullYear(), selection.getMonth(), selection.getDate() + n, 12))
    }

    function moveByMonths(n) {
        var y = selection.getFullYear()
        var m = selection.getMonth() + n
        var last = new Date(y, m + 1, 0).getDate()
        choose(new Date(y, m, Math.min(selection.getDate(), last), 12))
    }
    function changeMonth(d) {
        if (selectorOpen)
            closeSelector()
        moveByMonths(d)
        Sounds.playSound("toggle")
    }
    function goToToday() {
        if (selectorOpen)
            closeSelector()
        choose(nowTime)
        Sounds.playSound("toggle")
    }
    function goToMonth(a, m) {
        var last = new Date(a, m + 1, 0).getDate()
        choose(new Date(a, m, Math.min(selection.getDate(), last), 12))
        Sounds.playSound("toggle")
    }

    readonly property int offset: (new Date(year, month, 1).getDay() - firstDay + 7) % 7
    function dateOf(i) {
        return new Date(year, month, i - offset + 1, 12)
    }

    readonly property var selectedDay: {
        var _days = Weather.days
        return Weather.ofDate(selectedKey)
    }
    readonly property bool showsToday: selectedIsToday || selectedDay === null

    readonly property var notesDay: {
        var _n = Agenda.notes
        return Agenda.ofDay(selectedKey)
    }
    function focusNote(i) {
        Qt.callLater(function () {
            var it = notesRepeater.itemAt(Math.min(i, notesRepeater.count - 1))
            if (it)
                it.forceActiveFocus()
            else
                fieldNote.forceActiveFocus()
        })
    }

    property var exiting: ({})
    readonly property int exitDuration: Theme.reduceMotion ? 150 : 320

    function dismiss(keyName, remove) {
        if (exiting[keyName])
            return
        var s = Object.assign({}, exiting)
        s[keyName] = { fromValue: Date.now(), remove: remove }
        exiting = s
    }

    function rows(items) {
        var r = []
        for (var i = 0; i < items.count; i++)
            r.push(items === notesRepeater ? items.itemAt(i) : items.itemAtIndex(i))
        return r
    }

    function neighbor(items, i) {
        var f = rows(items)
        for (var j = i + 1; j < f.length; j++)
            if (f[j] && !exiting[f[j].keyName])
                return f[j]
        for (var k = i - 1; k >= 0; k--)
            if (f[k] && !exiting[f[k].keyName])
                return f[k]
        return null
    }
    function finishOutputs(everything) {
        var remain = ({}), finished = []
        for (var k in exiting) {
            if (everything || Date.now() - exiting[k].fromValue >= exitDuration)
                finished.push(exiting[k].remove)
            else
                remain[k] = exiting[k]
        }
        if (finished.length === 0)
            return

        var hasFocus = null, y = history.contentY
        ;[notesRepeater, history].forEach(items => rows(items).forEach(f => {
            if (f && f.activeFocus)
                hasFocus = { items: items, keyName: f.keyName }
        }))
        exiting = remain
        finished.forEach(remove => remove())
        history.forceLayout()
        history.contentY = Math.max(history.originY, Math.min(y, history.originY + history.contentHeight - history.height))
        if (hasFocus)
            Qt.callLater(function () {

                var i = hasFocus.items === history ? history.model.findIndex(m => "h" + m.keyName === hasFocus.keyName) : -1
                if (i >= 0)
                    history.positionViewAtIndex(i, ListView.Contain)
                var f = rows(hasFocus.items).find(it => it && it.keyName === hasFocus.keyName)
                if (f) {
                    f.forceActiveFocus()
                    if (i >= 0)
                        display(f)
                }
            })
    }
    Timer {
        interval: 30
        repeat: true
        running: Object.keys(win.exiting).length > 0
        onTriggered: win.finishOutputs(false)
    }
    Component.onDestruction: {
        for (var k in exiting)
            exiting[k].remove()
    }
    function addNote() {
        if (Agenda.add(selectedKey, fieldNote.text)) {
            fieldNote.text = ""
            Sounds.playSound("toggle")
        }
    }

    function display(it) {
        if (!it || !flick)
            return
        var p = it.mapToItem(flick.contentItem, 0, 0)
        if (p.y < flick.contentY)
            flick.contentY = Math.max(0, p.y - 8)
        else if (p.y + it.height > flick.contentY + flick.height)
            flick.contentY = Math.max(0, Math.min(flick.contentHeight - flick.height, p.y + it.height - flick.height + 8))
    }

    function focusHistory() {
        Qt.callLater(function () {
            if (ShellState.history.length > 0) {
                history.currentIndex = 0
                history.positionViewAtIndex(0, ListView.Beginning)
                var it = history.itemAtIndex(0)
                if (it) {
                    it.forceActiveFocus()
                    win.display(it)
                    return
                }
            }
            if (clearButton.visible)
                clearButton.forceActiveFocus()
            else
                grid.forceActiveFocus()
        })
    }

    onAboutToOpen: {
        nowTime = new Date()
        selection = noon(nowTime)
        selectorOpen = false
        weekOpen = false
        Weather.aboutToOpen()
        if (ShellState.calendarFocusHistory) {
            historyFolded = false
            focusHistory()
        } else {
            historyFolded = true
            Qt.callLater(function () {
                grid.forceActiveFocus()
            })
        }
    }
    Connections {
        target: ShellState
        function onCalendarHistoryRequestsChanged() {
            if (ShellState.calendarOpen && ShellState.calendarFocusHistory) {
                win.historyFolded = false
                win.focusHistory()
            }
        }
    }

    component Chip: Rectangle {
        id: chip
        property string text: ""
        property string arrow: ""
        property string mark: ""
        property string label: text
        property color ink: Theme.text
        signal pressed()
        height: 26
        radius: Theme.capsule(height)
        color: zone.pressed ? Theme.pressed : (zone.containsMouse || activeFocus ? Theme.hoverSoft : "transparent")
        activeFocusOnTab: true
        Keys.onReturnPressed: chip.pressed()
        Keys.onEnterPressed: chip.pressed()
        Keys.onSpacePressed: chip.pressed()
        onActiveFocusChanged: if (activeFocus) win.display(chip)
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.focusable: true
        Accessible.onPressAction: chip.pressed()
        scale: zone.pressed && win.motion ? 0.94 : 1
        Behavior on color {
            enabled: win.motion
            ColorAnimation { duration: 140 }
        }
        Behavior on scale {
            enabled: win.motion
            NumberAnimation { duration: 100; easing.type: Easing.OutCubic }
        }
        Row {
            visible: chip.arrow === ""
            anchors.centerIn: parent
            spacing: 3
            Label {
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideNone
                color: chip.ink
                text: chip.text
            }
            IcoGlyph {
                visible: chip.mark !== ""
                anchors.verticalCenter: parent.verticalCenter
                width: 10
                height: 10
                thickness: 2.6
                kindName: chip.mark === "up" ? "chevronUp" : "chevronDown"
                color: chip.ink
            }
        }
        Shape {
            visible: chip.arrow !== ""
            anchors.centerIn: parent
            width: 12
            height: 12
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: chip.ink
                strokeWidth: 1.9
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: chip.arrow === "leftEdge" ? "M7.5 1.5 L3 6 L7.5 10.5" : "M4.5 1.5 L9 6 L4.5 10.5"
                }
            }
        }
        MouseArea {
            id: zone
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: Sounds.playSound("hover")
            onClicked: chip.pressed()
        }
        FocusRing {
            display: chip.activeFocus
            cornerRadius: chip.radius
        }
    }

    FocusScope {
        id: root
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeCalendar()

        Glass {
            id: glass
            elevation: 3
            cornerRadius: Theme.panelRadius
            revive: false
            width: win.boxWidth
            x: Math.round((win.width - width) / 2)
            y: win.topGap - (1 - win.popupEntrance) * Theme.shiftPopup
            opacity: win.popupOpacity
            transformOrigin: Item.Top
            scale: Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.popupEntrance))
            height: Math.min(content.implicitHeight + 14 + 12, win.maxHeight)

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
                onPressed: grid.forceActiveFocus()
            }

            Flickable {
                id: flick
                x: 14
                y: 14
                width: parent.width - 28
                height: parent.height - 26
                contentWidth: width
                contentHeight: content.implicitHeight
                clip: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                Elastic { id: flickElastic; view: flick }
                interactive: contentHeight > height + 1

                Rectangle {
                    parent: flick
                    visible: flick.contentHeight > flick.height + 1
                    x: flick.width - 3
                    y: flick.visibleArea.yPosition * flick.height
                    width: 3
                    height: Math.max(18, flick.visibleArea.heightRatio * flick.height)
                    radius: 1.5
                    color: Theme.controlBorder
                    opacity: 0.6
                    z: 20
                }

                Column {
                    id: content
                    width: flick.width
                    spacing: 6

                    Item {
                        width: parent.width
                        height: 28

                        Rectangle {
                            id: heading
                            anchors.left: parent.left
                            anchors.right: today.visible ? today.left : arrows.left
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            height: 28
                            radius: Theme.capsule(height)
                            color: titleArea.pressed ? Theme.pressed
                                : (titleArea.containsMouse || activeFocus || win.selectorOpen ? Theme.hoverSoft : "transparent")
                            activeFocusOnTab: true
                            Keys.onReturnPressed: win.toggleSelector()
                            Keys.onEnterPressed: win.toggleSelector()
                            Keys.onSpacePressed: win.toggleSelector()
                            onActiveFocusChanged: if (activeFocus) win.display(heading)
                            Accessible.role: Accessible.Button
                            Accessible.name: I18n.t("cal.month_year", { text: win.months[win.month] + " " + win.year })
                            Accessible.description: win.selectorOpen ? I18n.t("cal.close_selector") : I18n.t("cal.open_selector")
                            Accessible.focusable: true
                            Accessible.onPressAction: win.toggleSelector()
                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 12
                                spacing: 4
                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.min(implicitWidth, parent.width - 16)
                                    font.pixelSize: Theme.letter(15)
                                    font.weight: Font.Bold
                                    text: win.months[win.month] + " " + win.year
                                    Accessible.ignored: true
                                }
                                IcoGlyph {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 11
                                    height: 11
                                    thickness: 2.6
                                    kindName: win.selectorOpen ? "chevronUp" : "chevronDown"
                                    color: Theme.link
                                }
                            }
                            MouseArea {
                                id: titleArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: Sounds.playSound("hover")
                                onClicked: win.toggleSelector()
                            }
                            FocusRing {
                                display: heading.activeFocus
                                cornerRadius: heading.radius
                            }
                        }
                        Chip {
                            id: today
                            visible: !win.selectedIsToday
                            anchors.right: arrows.left
                            anchors.rightMargin: 2
                            anchors.verticalCenter: parent.verticalCenter
                            width: 42
                            text: I18n.t("cal.today")
                            label: I18n.t("cal.return_today")
                            ink: Theme.link
                            onPressed: {
                                win.goToToday()
                                grid.forceActiveFocus()
                            }
                        }
                        Row {
                            id: arrows
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 0
                            Chip {
                                width: 28
                                arrow: "leftEdge"
                                label: I18n.t("cal.month_previous")
                                onPressed: win.changeMonth(-1)
                            }
                            Chip {
                                width: 28
                                arrow: "der"
                                label: I18n.t("cal.month_next")
                                onPressed: win.changeMonth(1)
                            }
                        }
                    }

                    Item {
                        id: monthArea
                        width: parent.width
                        height: 206

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                            onWheel: wheel => {
                                wheel.accepted = true
                                var n = wheelMonth.steps(wheel)
                                if (n !== 0 && !win.selectorOpen)
                                    win.changeMonth(-n)
                            }
                        }

                        Item {
                            id: grid
                            anchors.fill: parent
                            visible: !win.selectorOpen
                            activeFocusOnTab: visible
                            Accessible.role: Accessible.Table
                            Accessible.name: I18n.t("cal.calendar_of", { month: win.midSentence(win.months[win.month]), year: win.year })
                                + ". " + I18n.t("cal.day_chosen", { date: win.selectedDateLong })
                            Accessible.description: I18n.t("cal.help_days")
                            Accessible.focusable: true
                            onActiveFocusChanged: if (activeFocus) win.display(grid)
                            Keys.onPressed: event => {
                                var may = (event.modifiers & Qt.ShiftModifier) !== 0
                                var intoWeek = (win.selection.getDay() - win.firstDay + 7) % 7
                                if (event.key === Qt.Key_Left)
                                    win.moveByDays(-1)
                                else if (event.key === Qt.Key_Right)
                                    win.moveByDays(1)
                                else if (event.key === Qt.Key_Up)
                                    win.moveByDays(-7)
                                else if (event.key === Qt.Key_Down)
                                    win.moveByDays(7)
                                else if (event.key === Qt.Key_PageUp)
                                    win.moveByMonths(may ? -12 : -1)
                                else if (event.key === Qt.Key_PageDown)
                                    win.moveByMonths(may ? 12 : 1)
                                else if (event.key === Qt.Key_Home)
                                    win.moveByDays(-intoWeek)
                                else if (event.key === Qt.Key_End)
                                    win.moveByDays(6 - intoWeek)
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    fieldNote.forceActiveFocus()
                                } else
                                    return
                                event.accepted = true
                            }

                            Column {
                                width: parent.width
                                Row {
                                    width: parent.width
                                    Repeater {
                                        model: win.letters
                                        Label {
                                            required property string modelData
                                            required property int index
                                            width: parent.width / 7
                                            height: 20
                                            horizontalAlignment: Text.AlignHCenter
                                            verticalAlignment: Text.AlignVCenter
                                            kindName: "meta"
                                            font.weight: Font.DemiBold
                                            color: Theme.dimmed
                                            text: modelData
                                        }
                                    }
                                }
                                Grid {
                                    id: lattice
                                    columns: 7
                                    width: parent.width
                                    readonly property real slot: width / 7
                                    Repeater {
                                        model: 42
                                        Item {
                                            id: cell
                                            required property int index
                                            readonly property date day: win.dateOf(index)
                                            readonly property string keyDate: Weather.keyName(day)
                                            readonly property bool inMonth: day.getMonth() === win.month
                                            readonly property bool isToday: win.sameDay(day, win.nowTime)
                                            readonly property bool chosen: win.sameDay(day, win.selection)
                                            readonly property var summaryText: Agenda.summaryText[keyDate]
                                            readonly property int total: summaryText ? summaryText.total : 0
                                            readonly property int pending: summaryText ? summaryText.pending : 0
                                            width: lattice.slot
                                            height: 30
                                            Accessible.role: Accessible.Cell
                                            Accessible.name: I18n.t("cal.date", { n: day.getDate(), month: win.midSentence(win.months[day.getMonth()]) })
                                                + (isToday ? I18n.t("cal.is_today") : "")
                                                + (total > 0 ? ", " + (total === 1 ? I18n.t("cal.n_notes_1") : I18n.t("cal.n_notes", { n: total })) : "")
                                            Accessible.selected: chosen
                                            Accessible.onPressAction: {
                                                win.choose(day)
                                                grid.forceActiveFocus()
                                            }

                                            Rectangle {
                                                anchors.centerIn: parent
                                                width: 28
                                                height: 26
                                                radius: 13
                                                color: cell.isToday ? Theme.primary
                                                    : (cell.chosen ? Theme.accentSoft
                                                        : (dayArea.containsMouse ? Theme.hoverSoft : "transparent"))
                                                border.width: cell.chosen ? 1.5 : 0
                                                border.color: cell.isToday ? Theme.text : Theme.indicator
                                                Behavior on color {
                                                    enabled: win.motion
                                                    ColorAnimation { duration: 100 }
                                                }
                                                Label {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    y: cell.total > 0 ? 2 : (parent.height - height) / 2
                                                    elide: Text.ElideNone
                                                    text: cell.day.getDate()
                                                    font.weight: cell.isToday || cell.chosen ? Font.Bold : (cell.inMonth ? Font.DemiBold : Font.Normal)
                                                    color: cell.isToday ? Theme.textOnAccent
                                                        : (cell.inMonth ? Theme.text : Theme.dimmed)
                                                }

                                                Rectangle {
                                                    visible: cell.total > 0
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    y: parent.height - 7
                                                    width: 4
                                                    height: 4
                                                    radius: 2
                                                    color: cell.isToday ? Theme.textOnAccent : Theme.indicator
                                                    opacity: cell.pending > 0 ? 1 : 0.45
                                                }
                                                FocusRing {
                                                    display: grid.activeFocus && cell.chosen
                                                    cornerRadius: 13
                                                    slack: 1
                                                }
                                            }
                                            MouseArea {
                                                id: dayArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    win.choose(cell.day)
                                                    grid.forceActiveFocus()
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        FocusScope {
                            id: selector
                            anchors.fill: parent
                            visible: win.selectorOpen
                            property int selectedYear: win.year
                            property int monthIndex: win.month
                            Accessible.role: Accessible.Pane
                            Accessible.name: I18n.t("cal.selector", { year: selectedYear })
                            Accessible.focusable: true
                            function apply() {
                                win.goToMonth(selectedYear, monthIndex)
                                win.closeSelector()
                            }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Left)
                                    monthIndex = Math.max(0, monthIndex - 1)
                                else if (event.key === Qt.Key_Right)
                                    monthIndex = Math.min(11, monthIndex + 1)
                                else if (event.key === Qt.Key_Up)
                                    monthIndex = Math.max(0, monthIndex - 3)
                                else if (event.key === Qt.Key_Down)
                                    monthIndex = Math.min(11, monthIndex + 3)
                                else if (event.key === Qt.Key_PageUp)
                                    selectedYear = Math.max(1900, selectedYear - 1)
                                else if (event.key === Qt.Key_PageDown)
                                    selectedYear = Math.min(2200, selectedYear + 1)
                                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                                    apply()
                                else if (event.key === Qt.Key_Escape)
                                    win.closeSelector()
                                else
                                    return
                                event.accepted = true
                            }
                            Row {
                                id: yearRow
                                anchors.horizontalCenter: parent.horizontalCenter
                                spacing: 6
                                Chip {
                                    width: 28
                                    arrow: "leftEdge"
                                    label: I18n.t("cal.year_previous")
                                    onPressed: selector.selectedYear = Math.max(1900, selector.selectedYear - 1)
                                }
                                Label {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 64
                                    horizontalAlignment: Text.AlignHCenter
                                    font.pixelSize: Theme.letter(15)
                                    font.weight: Font.Bold
                                    text: selector.selectedYear
                                    Accessible.role: Accessible.Heading
                                    Accessible.name: I18n.t("cal.year", { year: selector.selectedYear })
                                }
                                Chip {
                                    width: 28
                                    arrow: "der"
                                    label: I18n.t("cal.year_next")
                                    onPressed: selector.selectedYear = Math.min(2200, selector.selectedYear + 1)
                                }
                            }
                            Grid {
                                anchors.top: yearRow.bottom
                                anchors.topMargin: 8
                                anchors.horizontalCenter: parent.horizontalCenter
                                columns: 3
                                spacing: 4
                                Repeater {
                                    model: win.months
                                    Rectangle {
                                        id: monthCell
                                        required property string modelData
                                        required property int index
                                        readonly property bool current: index === win.month && selector.selectedYear === win.year
                                        readonly property bool isFocused: selector.activeFocus && selector.monthIndex === index
                                        width: 82
                                        height: 36
                                        radius: Theme.capsule(height)
                                        color: monthCellArea.pressed ? Theme.pressed
                                            : (monthCell.current ? Theme.accentSoft : (monthCellArea.containsMouse || selector.monthIndex === index ? Theme.hoverSoft : "transparent"))
                                        border.width: monthCell.current ? 1.5 : 0
                                        border.color: Theme.indicator
                                        Accessible.role: Accessible.Button
                                        Accessible.name: modelData + " " + selector.selectedYear
                                        Accessible.onPressAction: {
                                            selector.monthIndex = monthCell.index
                                            selector.apply()
                                        }
                                        Label {
                                            anchors.centerIn: parent
                                            width: parent.width - 8
                                            horizontalAlignment: Text.AlignHCenter
                                            text: monthCell.modelData
                                            font.weight: monthCell.current ? Font.Bold : Font.DemiBold
                                        }
                                        MouseArea {
                                            id: monthCellArea
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: Sounds.playSound("hover")
                                            onClicked: {
                                                selector.monthIndex = monthCell.index
                                                selector.apply()
                                            }
                                        }
                                        FocusRing {
                                            display: monthCell.isFocused
                                            cornerRadius: monthCell.radius
                                            slack: 0
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Divider { above: 2; below: 4 }
                    Item {
                        width: parent.width
                        height: 22
                        Label {
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            font.weight: Font.Bold
                            text: win.selectedIsToday ? I18n.t("cal.today_date", { date: win.selectedDateLong }) : win.selectedDateLong
                            Accessible.role: Accessible.Heading
                            Accessible.name: I18n.t("cal.notes_of", { date: win.selectedDateLong })
                        }
                    }
                    Column {
                        width: parent.width
                        Repeater {
                            id: notesRepeater
                            model: win.notesDay
                            Rectangle {
                                id: noteRow
                                required property var modelData
                                required property int index
                                readonly property string keyName: "n" + modelData.id
                                readonly property bool isLeaving: outputNote.fromValue !== 0
                                width: parent.width
                                height: 30 * outputNote.gap
                                opacity: outputNote.presence
                                clip: isLeaving
                                enabled: !isLeaving
                                radius: Theme.capsule(height)
                                color: activeFocus ? Theme.hoverSoft : (noteArea.containsMouse ? Theme.hoverSoft : "transparent")
                                activeFocusOnTab: !isLeaving
                                OutputRow {
                                    id: outputNote
                                    fromValue: win.exiting[noteRow.keyName]?.fromValue ?? 0
                                }
                                onActiveFocusChanged: if (activeFocus) win.display(noteRow)
                                Accessible.role: Accessible.CheckBox
                                Accessible.name: modelData.text + (modelData.hour !== "" ? ", " + modelData.hour : "")
                                Accessible.description: I18n.t("cal.help_task")
                                Accessible.checkable: true
                                Accessible.checked: modelData.isDone
                                Accessible.focusable: true
                                Accessible.onToggleAction: noteRow.toggle()
                                function toggle() {
                                    var i = noteRow.index
                                    Agenda.toggleDone(noteRow.modelData.id)
                                    Sounds.playSound("toggle")
                                    win.focusNote(i)
                                }
                                function remove() {
                                    var id = noteRow.modelData.id
                                    var sig = win.neighbor(notesRepeater, noteRow.index)
                                    win.dismiss(noteRow.keyName, () => Agenda.remove(id))
                                    Sounds.playSound("toggle")
                                    if (sig)
                                        sig.forceActiveFocus()
                                    else
                                        fieldNote.forceActiveFocus()
                                }
                                Keys.onReturnPressed: noteRow.toggle()
                                Keys.onEnterPressed: noteRow.toggle()
                                Keys.onSpacePressed: noteRow.toggle()
                                Keys.onDeletePressed: noteRow.remove()
                                Keys.onUpPressed: {
                                    var prev = null
                                    for (var i = noteRow.index - 1; i >= 0 && !prev; i--)
                                        if (!notesRepeater.itemAt(i).isLeaving)
                                            prev = notesRepeater.itemAt(i)
                                    if (prev)
                                        prev.forceActiveFocus()
                                    else
                                        grid.forceActiveFocus()
                                }
                                Keys.onDownPressed: {
                                    var sig = null
                                    for (var i = noteRow.index + 1; i < notesRepeater.count && !sig; i++)
                                        if (!notesRepeater.itemAt(i).isLeaving)
                                            sig = notesRepeater.itemAt(i)
                                    if (sig)
                                        sig.forceActiveFocus()
                                    else
                                        fieldNote.forceActiveFocus()
                                }
                                MouseArea {
                                    id: noteArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: noteRow.forceActiveFocus()
                                }

                                Rectangle {
                                    id: cellNote
                                    x: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 16
                                    height: 16
                                    radius: 5
                                    color: noteRow.modelData.isDone ? Theme.accentSoft : "transparent"
                                    border.width: 1.5
                                    border.color: noteRow.modelData.isDone ? Theme.indicator : Theme.controlBorder
                                    IcoGlyph {
                                        visible: noteRow.modelData.isDone
                                        anchors.centerIn: parent
                                        width: 10
                                        height: 10
                                        thickness: 3
                                        kindName: "check"
                                        color: Theme.link
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -5
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: noteRow.toggle()
                                    }
                                }
                                Label {
                                    anchors.left: cellNote.right
                                    anchors.leftMargin: 8
                                    anchors.right: noteTime.visible ? noteTime.left : deleteNote.left
                                    anchors.rightMargin: 6
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: noteRow.modelData.text
                                    font.strikeout: noteRow.modelData.isDone
                                    color: noteRow.modelData.isDone ? Theme.dimmed : Theme.text
                                    Accessible.ignored: true
                                }
                                Label {
                                    id: noteTime
                                    visible: noteRow.modelData.hour !== ""
                                    anchors.right: deleteNote.left
                                    anchors.rightMargin: 4
                                    anchors.verticalCenter: parent.verticalCenter
                                    elide: Text.ElideNone
                                    mono: true
                                    kindName: "meta"
                                    color: noteRow.modelData.isDone || noteRow.modelData.notified ? Theme.dimmed : Theme.link
                                    text: noteRow.modelData.hour
                                    Accessible.ignored: true
                                }

                                Rectangle {
                                    id: deleteNote
                                    anchors.right: parent.right
                                    anchors.rightMargin: 3
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: deleteArea.pressed ? Theme.pressed : (deleteArea.containsMouse ? Theme.hover : "transparent")
                                    Accessible.role: Accessible.Button
                                    Accessible.name: I18n.t("cal.delete_note", { text: noteRow.modelData.text })
                                    Accessible.onPressAction: noteRow.remove()
                                    IcoGlyph {
                                        anchors.centerIn: parent
                                        width: 9
                                        height: 9
                                        thickness: 2.6
                                        kindName: "close"
                                        color: Theme.dimmed
                                    }
                                    MouseArea {
                                        id: deleteArea
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: noteRow.remove()
                                    }
                                }
                                FocusRing {
                                    display: noteRow.activeFocus
                                    cornerRadius: noteRow.radius
                                    slack: 0
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: noteBox
                        width: parent.width
                        height: 30
                        radius: Theme.capsule(height)
                        color: Theme.tooltip
                        border.width: 1
                        border.color: fieldNote.activeFocus ? Theme.indicator : Theme.divider
                        Accessible.role: Accessible.EditableText
                        Accessible.name: I18n.t("cal.add_to", { date: win.selectedDateLong })
                        Accessible.description: I18n.t("cal.help_note")
                        Accessible.focusable: true
                        TextInput {
                            id: fieldNote
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            maximumLength: 140
                            color: Theme.text
                            selectionColor: Theme.aeroBlue
                            selectedTextColor: Theme.textOnAccent
                            font.family: Paths.fontName
                            font.pixelSize: Theme.bodySize
                            font.weight: Font.DemiBold
                            activeFocusOnTab: true
                            onActiveFocusChanged: if (activeFocus) win.display(noteBox)
                            Keys.onReturnPressed: win.addNote()
                            Keys.onEnterPressed: win.addNote()
                            Keys.onEscapePressed: event => {
                                if (fieldNote.text !== "")
                                    fieldNote.text = ""
                                else
                                    ShellState.closeCalendar()
                                event.accepted = true
                            }
                            Keys.onUpPressed: event => {
                                var last = notesRepeater.itemAt(notesRepeater.count - 1)
                                if (last)
                                    last.forceActiveFocus()
                                else
                                    grid.forceActiveFocus()
                                event.accepted = true
                            }
                            Label {
                                visible: fieldNote.text === ""
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                kindName: "meta"
                                color: Theme.dimmed
                                text: I18n.t("cal.add_note")
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.IBeamCursor
                            onPressed: mouse => {
                                fieldNote.forceActiveFocus()
                                mouse.accepted = false
                            }
                        }
                        FocusRing {
                            display: fieldNote.activeFocus
                            cornerRadius: noteBox.radius
                        }
                    }

                    Divider { above: 4; below: 4 }
                    Item {
                        id: weather
                        width: parent.width
                        height: weatherLabel.height + 4 + weatherBody.height + (credit.visible ? credit.height : 0)
                        readonly property bool payload: Weather.hasData
                        readonly property bool noNet: Weather.status === "error"
                        readonly property bool off: Weather.status === "off" && !Weather.located
                        function tapped() {
                            if (off)
                                ShellState.openSettings("clipboard")
                            else
                                Weather.refresh()
                        }
                        readonly property var day: win.showsToday ? null : win.selectedDay
                        readonly property int shownCode: day ? day.code : Weather.code
                        readonly property bool isDayView: day ? true : Weather.isDay
                        readonly property real shownMax: day ? day.maxTemp : Weather.maxTemp
                        readonly property real shownMin: day ? day.minTemp : Weather.minTemp
                        readonly property int shownRain: day ? day.rain : Weather.rain
                        readonly property int shownWind: day ? day.wind : Weather.wind
                        readonly property string labelText: win.showsToday
                            ? (win.selectedIsToday ? I18n.t("cal.today") : I18n.t("cal.no_forecast_day"))
                            : win.selectedDateLong
                        Accessible.role: Accessible.StaticText
                        Accessible.name: payload ? I18n.t("cal.voice_weather", { status: labelText + ": " + Weather.blurb(shownCode), max: Theme.degrees(shownMax), min: Theme.degrees(shownMin) })
                        + (shownRain >= 0 ? I18n.t("cal.voice_rain", { n: shownRain }) : "")
                        + (shownWind >= 0 ? I18n.t(Theme.imperial ? "cal.voice_wind_mph" : "cal.voice_wind", { n: Theme.speed(shownWind) }) : "")
                            + ", " + Weather.label : I18n.t("cal.weather")
                        Accessible.description: noNet ? I18n.t("cal.no_connection") : ""

                        Item {
                            id: weatherLabel
                            width: parent.width
                            height: 26
                            Label {
                                anchors.left: parent.left
                                anchors.leftMargin: 4
                                anchors.right: weekButton.left
                                anchors.rightMargin: 6
                                anchors.verticalCenter: parent.verticalCenter
                                kindName: "meta"
                                font.weight: Font.Bold
                                color: Theme.dimmed
                                text: weather.payload ? weather.labelText + " · " + (weather.noNet ? I18n.t("cal.no_connection_min") : Weather.label) : I18n.t("cal.weather")
                                textFormat: Text.PlainText
                                Accessible.ignored: true
                            }
                            Chip {
                                id: weekButton
                                visible: weather.payload
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                width: 78
                                text: I18n.t("cal.week")
                                mark: win.weekOpen ? "up" : "down"
                                label: win.weekOpen ? I18n.t("cal.hide_week") : I18n.t("cal.view_week")
                                ink: Theme.link
                                onPressed: win.toggleWeek()
                            }
                        }

                        Label {
                            id: credit
                            visible: weather.payload
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.bottom: parent.bottom
                            height: Theme.letter(18)
                            verticalAlignment: Text.AlignBottom
                            kindName: "meta"
                            color: Theme.dimmed
                            font.underline: creditArea.containsMouse || activeFocus
                            text: I18n.t("cal.credit")
                            activeFocusOnTab: visible
                            function follow() {
                                Quickshell.execDetached([Paths.xdgOpen, "https://open-meteo.com"])
                            }
                            Keys.onReturnPressed: follow()
                            Keys.onEnterPressed: follow()
                            Keys.onSpacePressed: follow()
                            Accessible.role: Accessible.Link
                            Accessible.name: text
                            Accessible.onPressAction: follow()
                            MouseArea {
                                id: creditArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: credit.follow()
                            }
                        }

                        Item {
                            id: weatherBody
                            y: weatherLabel.height + 4
                            width: parent.width
                            height: weatherCard.height + week.height

                            Item {
                                id: weatherCard
                                width: parent.width
                                height: Math.round(62 * Math.max(1, Theme.textScale * 1.1))

                                activeFocusOnTab: !weather.payload
                                Keys.onReturnPressed: if (!weather.payload) weather.tapped()
                                Keys.onEnterPressed: if (!weather.payload) weather.tapped()
                                Keys.onSpacePressed: if (!weather.payload) weather.tapped()
                                onActiveFocusChanged: if (activeFocus) win.display(weatherCard)
                                Accessible.role: weather.payload ? Accessible.StaticText : Accessible.Button
                                Accessible.name: weather.payload ? "" : (weather.off ? I18n.t("cal.location_off") : Weather.status === "error" ? I18n.t("cal.retry_tooltip") : I18n.t("cal.querying"))
                                Accessible.focusable: !weather.payload
                                Accessible.onPressAction: if (!weather.payload) weather.tapped()
                                FocusRing {
                                    display: weatherCard.activeFocus
                                    cornerRadius: Theme.cardRadius
                                    slack: 0
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.cardRadius
                                    color: weatherArea.pressed ? Theme.pressed : (weatherArea.containsMouse ? Theme.hoverSoft : "transparent")
                                    Behavior on color {
                                        enabled: win.motion
                                        ColorAnimation { duration: 140 }
                                    }
                                }

                                Row {
                                    visible: weather.payload
                                    anchors.fill: parent
                                    anchors.leftMargin: 6
                                    anchors.rightMargin: 6
                                    spacing: 8
                                    IcoWeather {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: 36
                                        height: 36
                                        kindName: Weather.iconName(weather.shownCode, weather.isDayView)
                                        color: Theme.text
                                    }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 36 - Theme.letter(84) - 16
                                        spacing: 1
                                        Label {
                                            width: parent.width
                                            kindName: "hero"
                                            elide: Text.ElideNone
                                            text: win.showsToday ? Theme.degrees(Weather.temperature) + (Theme.imperial ? " °F" : " °C")
                                                : Theme.degrees(weather.shownMax) + "° / " + Theme.degrees(weather.shownMin) + "°"
                                        }
                                        Label {
                                            width: parent.width
                                            kindName: "meta"
                                            color: Theme.text
                                            text: Weather.blurb(weather.shownCode)
                                        }
                                        Label {
                                            width: parent.width
                                            visible: win.showsToday && isFinite(Weather.feel)
                                            kindName: "meta"
                                            color: Theme.text
                                            text: I18n.t("cal.feel", { n: Theme.degrees(Weather.feel) })
                                        }
                                    }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: Theme.letter(84)
                                        spacing: 1
                                        Label {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignRight
                                            kindName: "meta"
                                            color: Theme.text
                                            text: I18n.t("cal.max", { n: Theme.degrees(weather.shownMax) })
                                        }
                                        Label {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignRight
                                            kindName: "meta"
                                            color: Theme.text
                                            text: I18n.t("cal.min", { n: Theme.degrees(weather.shownMin) })
                                        }
                                        Label {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignRight
                                            kindName: "meta"
                                            color: Theme.text
                                            visible: weather.shownRain >= 0
                                            text: I18n.t("cal.rain", { n: weather.shownRain })
                                        }
                                        Label {
                                            width: parent.width
                                            horizontalAlignment: Text.AlignRight
                                            kindName: "meta"
                                            color: Theme.text
                                            visible: weather.shownWind >= 0
                                            text: I18n.t(Theme.imperial ? "cal.wind_mph" : "cal.wind", { n: Theme.speed(weather.shownWind) })
                                        }
                                    }
                                }

                                Label {
                                    visible: !weather.payload
                                    anchors.centerIn: parent
                                    width: parent.width - 8
                                    horizontalAlignment: Text.AlignHCenter
                                    kindName: "meta"
                                    color: Theme.text
                                    text: weather.off ? I18n.t("cal.location_off")
                                        : Weather.status === "error" ? I18n.t("cal.retry")
                                        : I18n.t("cal.loading_weather")
                                    textFormat: Text.PlainText
                                }
                                MouseArea {
                                    id: weatherArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (weather.payload)
                                            win.toggleWeek()
                                        else
                                            weather.tapped()
                                    }
                                }
                            }

                            Item {
                                id: week
                                y: weatherCard.height
                                width: parent.width
                                height: win.weekOpen && weather.payload ? Math.round(106 * Math.max(1, Theme.textScale)) : 0
                                clip: true
                                visible: height > 0.5
                                opacity: win.weekOpen ? 1 : 0
                                Behavior on height {
                                    enabled: win.motion
                                    NumberAnimation { duration: 180; easing.type: Easing.OutCubic }
                                }
                                Behavior on opacity {
                                    enabled: win.motion
                                    NumberAnimation { duration: 140 }
                                }
                                Accessible.role: Accessible.List
                                Accessible.name: I18n.t("cal.forecast")
                                Row {
                                    y: 6
                                    width: parent.width
                                    Repeater {
                                        model: Weather.days
                                        Rectangle {
                                            id: weekday
                                            required property var modelData
                                            required property int index
                                            readonly property date day: new Date(Number(modelData.date.substring(0, 4)),
                                                Number(modelData.date.substring(5, 7)) - 1, Number(modelData.date.substring(8, 10)), 12)
                                            readonly property bool selected: win.sameDay(day, win.selection)
                                            readonly property bool isTodayCell: win.sameDay(day, win.nowTime)
                                            width: parent.width / 7
                                            height: 96
                                            radius: Theme.cardRadius
                                            color: weekdayArea.pressed ? Theme.pressed
                                                : (weekday.selected ? Theme.accentSoft : (weekdayArea.containsMouse || activeFocus ? Theme.hoverSoft : "transparent"))
                                            border.width: weekday.selected ? 1 : 0
                                            border.color: Theme.indicator
                                            activeFocusOnTab: win.weekOpen
                                            onActiveFocusChanged: if (activeFocus) win.display(weekday)
                                            Keys.onReturnPressed: win.chooseInWeek(weekday.day)
                                            Keys.onEnterPressed: win.chooseInWeek(weekday.day)
                                            Keys.onSpacePressed: win.chooseInWeek(weekday.day)
                                            Keys.onLeftPressed: {
                                                var p = parent.children[weekday.index - 1]
                                                if (p && weekday.index > 0)
                                                    p.forceActiveFocus()
                                            }
                                            Keys.onRightPressed: {
                                                var p = parent.children[weekday.index + 1]
                                                if (p && weekday.index + 1 < Weather.days.length)
                                                    p.forceActiveFocus()
                                            }
                                            Accessible.role: Accessible.Button
                                            Accessible.name: I18n.t("cal.day_forecast", { day: win.weekDays[day.getDay()] + " " + day.getDate(), status: Weather.blurb(modelData.code), max: Theme.degrees(modelData.maxTemp), min: Theme.degrees(modelData.minTemp) })
                                    + (modelData.rain > 0 ? I18n.t("cal.voice_rain", { n: modelData.rain }) : "")
                                            Accessible.selected: selected
                                            Accessible.focusable: true
                                            Accessible.onPressAction: win.chooseInWeek(weekday.day)
                                            Column {
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                anchors.top: parent.top
                                                anchors.topMargin: 5
                                                spacing: 1
                                                Label {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    kindName: "meta"
                                                    elide: Text.ElideNone
                                                    font.weight: weekday.isTodayCell ? Font.Bold : Font.DemiBold
                                                    color: weekday.isTodayCell ? Theme.link : Theme.text
                                                    text: weekday.isTodayCell ? I18n.t("cal.today") : win.shortDays[weekday.day.getDay()]
                                                }
                                                IcoWeather {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    width: 24
                                                    height: 24
                                                    kindName: Weather.iconName(weekday.modelData.code, true)
                                                    color: Theme.text
                                                }
                                                Label {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    kindName: "meta"
                                                    elide: Text.ElideNone
                                                    color: Theme.link
                                                    font.weight: Font.DemiBold

                                                    text: weekday.modelData.rain > 0 ? weekday.modelData.rain + " %" : " "
                                                }
                                                Label {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    kindName: "meta"
                                                    elide: Text.ElideNone
                                                    color: Theme.text
                                                    font.weight: Font.DemiBold
                                                    text: Theme.degrees(weekday.modelData.maxTemp) + "°"
                                                }
                                                Label {
                                                    anchors.horizontalCenter: parent.horizontalCenter
                                                    kindName: "meta"
                                                    elide: Text.ElideNone
                                                    text: Theme.degrees(weekday.modelData.minTemp) + "°"
                                                }
                                            }
                                            MouseArea {
                                                id: weekdayArea
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onEntered: Sounds.playSound("hover")
                                                onClicked: win.chooseInWeek(weekday.day)
                                            }
                                            FocusRing {
                                                display: weekday.activeFocus
                                                cornerRadius: weekday.radius
                                                slack: 0
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Divider { above: 4; below: 0 }
                    Item {
                        width: parent.width
                        height: 28
                        Label {
                            anchors.left: parent.left
                            anchors.leftMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            kindName: "meta"
                            font.weight: Font.Bold
                            color: Theme.dimmed
                            text: I18n.t("cal.notifications")
                            Accessible.role: Accessible.Heading
                            Accessible.name: text
                        }
                        Row {
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Chip {
                                id: foldButton
                                visible: ShellState.history.length > 2
                                text: win.historyFolded ? I18n.t("cal.see_all", { n: ShellState.history.length }) : I18n.t("cal.fold")
                                label: win.historyFolded
                                    ? I18n.t("cal.see_all_tooltip", { n: ShellState.history.length })
                                    : I18n.t("cal.fold_tooltip")
                                width: 76
                                ink: Theme.link
                                onPressed: win.historyFolded = !win.historyFolded
                            }
                            Chip {
                                id: clearButton
                                visible: ShellState.history.length > 0
                                width: 62
                                text: I18n.t("cal.clear")
                                label: I18n.t("cal.clean_tooltip")
                                ink: Theme.link
                                onPressed: {
                                    ShellState.clearHistory()
                                    grid.forceActiveFocus()
                                }
                            }
                        }
                    }
                    Label {
                        visible: ShellState.history.length === 0
                        x: 4
                        width: parent.width - 8
                        kindName: "meta"
                        color: Theme.dimmed
                        text: I18n.t("cal.none")
                    }

                    Item {
                        visible: ShellState.history.length > 0
                        width: parent.width
                        height: history.height
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.NoButton
                            onWheel: wheel => wheel.accepted = true
                        }
                        ListView {
                            id: history
                            width: parent.width
                            height: Math.min(contentHeight, win.historyFolded ? 140 : 190)
                            clip: true
                            interactive: contentHeight > height
                            boundsBehavior: Flickable.StopAtBounds
                            Elastic { id: historyElastic; view: history }
                            model: win.historyFolded ? ShellState.history.slice(0, 2) : ShellState.history
                            Accessible.role: Accessible.List
                            Accessible.name: I18n.t("cal.history")
                            delegate: Rectangle {
                                id: entry
                                required property var modelData
                                required property int index
                                readonly property string keyName: "h" + modelData.keyName
                                readonly property bool isLeaving: outputNotice.fromValue !== 0
                                width: history.width
                                height: (entranceTexts.implicitHeight + 12) * outputNotice.gap
                                opacity: outputNotice.presence
                                clip: isLeaving
                                enabled: !isLeaving
                                radius: Theme.cardRadius
                                color: activeFocus ? Theme.hoverSoft : "transparent"
                                activeFocusOnTab: !isLeaving
                                OutputRow {
                                    id: outputNotice
                                    fromValue: win.exiting[entry.keyName]?.fromValue ?? 0
                                }
                                onActiveFocusChanged: if (activeFocus) win.display(entry)
                                Accessible.role: Accessible.ListItem
                                Accessible.name: I18n.phrase(modelData.app) + ", " + Theme.timeText(new Date(modelData.hour)) + ". "
                                    + modelData.summaryText + (modelData.bodyText ? ". " + modelData.bodyText : "")
                                Accessible.description: (modelData.critical ? I18n.t("cal.critical") : "") + I18n.t("cal.delete_hint")
                                Accessible.focusable: true
                                Keys.onUpPressed: {
                                    var i = entry.index - 1
                                    while (i >= 0 && win.exiting["h" + history.model[i].keyName])
                                        i--
                                    if (i >= 0) {
                                        history.positionViewAtIndex(i, ListView.Contain)
                                        var prev = history.itemAtIndex(i)
                                        if (prev)
                                            prev.forceActiveFocus()
                                    } else if (clearButton.visible) {
                                        clearButton.forceActiveFocus()
                                    }
                                }
                                Keys.onDownPressed: {
                                    var i = entry.index + 1
                                    while (i < history.count && win.exiting["h" + history.model[i].keyName])
                                        i++
                                    if (i < history.count) {
                                        history.positionViewAtIndex(i, ListView.Contain)
                                        var sig = history.itemAtIndex(i)
                                        if (sig)
                                            sig.forceActiveFocus()
                                    }
                                }
                                Keys.onDeletePressed: {
                                    var n = entry.modelData.keyName
                                    var targetValue = win.neighbor(history, entry.index)
                                    win.dismiss(entry.keyName, () => ShellState.removeNotification(n))
                                    if (targetValue) {
                                        history.positionViewAtIndex(targetValue.index, ListView.Contain)
                                        targetValue.forceActiveFocus()
                                    } else {
                                        grid.forceActiveFocus()
                                    }
                                }
                                Keys.onEscapePressed: ShellState.closeCalendar()
                                Rectangle {
                                    visible: entry.modelData.critical
                                    x: 4
                                    y: 11
                                    width: 6
                                    height: 6
                                    radius: 3
                                    color: Theme.coral
                                }
                                Column {
                                    id: entranceTexts
                                    x: entry.modelData.critical ? 16 : 4
                                    y: 5
                                    width: parent.width - x - 4
                                    spacing: 1
                                    Label {
                                        width: parent.width
                                        kindName: "meta"
                                        color: Theme.dimmed
                                        text: I18n.phrase(entry.modelData.app) + " · " + Theme.timeText(new Date(entry.modelData.hour))
                                    }
                                    Label {
                                        width: parent.width
                                        visible: text !== ""
                                        font.weight: Font.Bold
                                        text: entry.modelData.summaryText
                                    }
                                    Label {
                                        width: parent.width
                                        visible: text !== ""
                                        kindName: "meta"
                                        color: Theme.dimmed
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 2
                                        text: entry.modelData.bodyText
                                    }
                                }
                                FocusRing {
                                    display: entry.activeFocus
                                    cornerRadius: entry.radius
                                    slack: 0
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    function toggleSelector() {
        if (selectorOpen)
            closeSelector()
        else
            openSelector()
    }
    function openSelector() {
        selector.selectedYear = year
        selector.monthIndex = month
        selectorOpen = true
        Sounds.playSound("toggle")
        Qt.callLater(function () {
            selector.forceActiveFocus()
        })
    }
    function closeSelector() {
        selectorOpen = false
        Qt.callLater(function () {
            grid.forceActiveFocus()
        })
    }
    function toggleWeek() {
        weekOpen = !weekOpen
        Sounds.playSound("toggle")
        if (weekOpen)
            Qt.callLater(function () {
                win.display(week)
            })
    }
    function chooseInWeek(f) {
        choose(f)
        Sounds.playSound("toggle")
    }
}
