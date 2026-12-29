// SPDX-License-Identifier: GPL-3.0-or-later
// The bar segment with the focused window and its column controls.

pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: root

    required property string screenName

    readonly property bool hasWindow: AppFocus.hasWindow
    readonly property bool isOpen: ShellState.appOpen && ShellState.appScreen === screenName

    readonly property bool hasCapsule: hasWindow && NiriState.hasNiri && NiriState.available
        && NiriState.focusedWindowOutput === screenName
    readonly property var columnList: NiriState.activeWorkspaceColumns(screenName)
    readonly property bool floats: NiriState.floatingFocused
    readonly property bool fullscreen: NiriState.fullscreenFocused
    readonly property int ratio: NiriState.focusedRatio

    readonly property bool displayColumns: columnList.length > 1
    readonly property bool displayWidth: floats || fullscreen || (ratio > 0 && ratio !== 100)

    readonly property int lastPeriod: 130
    readonly property int markWidth: 8

    readonly property int gap: 4
    readonly property int slotMin: 15

    readonly property bool pointerHovered: hoverCapsule.hovered
    readonly property int graceOutput: 250
    readonly property int graceKeypress: 1500
    property bool freezing: false
    onPointerHoveredChanged: {
        if (pointerHovered) {
            release.stop()
            freezing = true
        } else if (freezing) {
            releaseAfter(graceOutput)
        }
    }
    function releaseAfter(ms) {
        release.interval = ms
        release.restart()
    }
    function activate() {
        freezing = true
        if (!pointerHovered)
            releaseAfter(graceKeypress)
    }

    Timer {
        id: release
        onTriggered: {
            if (!root.pointerHovered)
                root.freezing = false
        }
    }
    property real k: 0
    property real heldZone: 0
    property real heldColumns: 0
    property real heldStrip: 0
    property var heldSegments: []

    function slot(natural, frozen) {
        return natural + k * Math.max(0, frozen - natural)
    }
    readonly property real naturalZone: 16 + (AppFocus.iconPath !== "" ? 21 : 0) + Math.min(labelText.implicitWidth, maxName)
    readonly property real naturalCols: displayColumns ? columnRow.width + (displayWidth ? 6 : 0) : 0
    readonly property real naturalStrip: strip.visible ? 4 + strip.width : 0
    onNaturalColsChanged: {
        if (freezing)
            heldColumns = Math.max(heldColumns, naturalCols)
    }
    onNaturalStripChanged: {
        if (freezing)
            heldStrip = Math.max(heldStrip, naturalStrip)
    }
    onSegmentsChanged: {
        if (!freezing)
            return
        var a = heldSegments.slice()
        for (var i = 0; i < segments.length; i++)
            a[i] = Math.max(a[i] || 0, segments[i].slot)
        heldSegments = a
    }
    onFreezingChanged: {
        if (freezing) {

            collapse.stop()
            heldZone = slotArea.width
            heldColumns = slotColumns.width
            heldStrip = slotStrip.width
            var a = []
            for (var i = 0; i < segmentRepeater.count; i++) {
                var it = segmentRepeater.itemAt(i)
                a.push(it ? it.width : 0)
            }
            heldSegments = a
            k = 1
        } else if (Theme.reduceMotion) {
            k = 0
        } else {
            collapse.restart()
        }
    }
    NumberAnimation {
        id: collapse
        target: root
        property: "k"
        to: 0
        duration: Theme.durShort
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveExit
    }

    HoverHandler {
        id: hoverCapsule
        margin: Theme.barTopMargin + 4
    }

    Item {
        anchors.fill: parent
        anchors.topMargin: -(Theme.barTopMargin + 4)
        anchors.leftMargin: -4
        anchors.rightMargin: -4
        anchors.bottomMargin: -4
        z: 1
        PointHandler {
            onActiveChanged: {
                if (active)
                    root.activate()
            }
        }
    }

    implicitHeight: 26
    implicitWidth: row.width

    Accessible.role: Accessible.Button
    Accessible.name: I18n.t("bar.menu_of", { name: AppFocus.label })
    Accessible.description: hasWindow ? AppFocus.title : I18n.t("bar.desktop_no_window")

    readonly property int maxName: hasCapsule ? 180 : 220

    readonly property var segments: {
        var cols = root.columnList
        var n = cols.length
        var items = []
        var pivot = -1
        for (var i = 0; i < n; i++) {
            if (cols[i].isFocused)
                pivot = i
        }
        var boxWidths = []
        for (var j = 0; j < n; j++)
            boxWidths.push(Math.max(15, Math.min(28, Math.round(cols[j].ratio * 0.28))))
        var r = root.slotMin
        function slotOf(w) {
            return Math.max(r, w)
        }
        var pivotIndex = Math.max(0, pivot)
        var lo = 0
        var hi = n - 1
        if (n >= 8) {
            lo = Math.max(0, pivotIndex - 1)
            hi = Math.min(n - 1, pivotIndex + 1)
        }
        function total(a, b) {
            var t = (b - a) * gap
            for (var k = a; k <= b; k++)
                t += slotOf(boxWidths[k])
            if (a > 0)
                t += slotOf(markWidth) + gap
            if (b < n - 1)
                t += slotOf(markWidth) + gap
            return t
        }
        while (total(lo, hi) > lastPeriod && (lo < pivotIndex - 1 || hi > pivotIndex + 1)) {
            if (pivotIndex - lo > hi - pivotIndex)
                lo++
            else
                hi--
        }
        if (n > 0 && lo > 0)
            items.push({ kindName: "more", boxWidth: markWidth, slot: slotOf(markWidth), overflow: lo, targetValue: cols[lo - 1].windowId, side: "left" })
        for (var m = lo; m <= hi && n > 0; m++)
            items.push({ kindName: "col", boxWidth: boxWidths[m], slot: slotOf(boxWidths[m]), col: cols[m], idx: m })
        if (n > 0 && hi < n - 1)
            items.push({ kindName: "more", boxWidth: markWidth, slot: slotOf(markWidth), overflow: n - 1 - hi, targetValue: cols[hi + 1].windowId, side: "right" })
        return items
    }
    readonly property int focusedIndex: {
        for (var i = 0; i < columnList.length; i++) {
            if (columnList[i].isFocused)
                return i
        }
        return -1
    }

    readonly property string textWidth: fullscreen ? I18n.t("bar.screen_short")
        : (floats ? I18n.t("bar.floating_short") : ratio + "\u202F%")

    WheelAxes {
        id: axes
    }

    property var asked: []
    property double askedAt: 0
    property int lastColumn: -1
    onFocusedIndexChanged: {
        if (focusedIndex >= 0)
            lastColumn = columnList[focusedIndex].windowId
    }
    Connections {
        target: NiriState
        function onFocusedIdChanged() {
            var i = root.asked.indexOf(NiriState.focusedId)
            root.asked = i >= 0 ? root.asked.slice(i + 1) : []
        }
    }
    function neighbor(d) {
        var nowTime = Date.now()
        if (nowTime - askedAt > 600)
            asked = []
        var ids = columnList.map(c => c.windowId)
        var base = asked.length > 0 ? ids.indexOf(asked[asked.length - 1]) : -1
        if (base < 0)
            base = focusedIndex
        var i = base + d
        if (base < 0) {
            if (!floats)
                return
            i = ids.indexOf(lastColumn)
            if (i < 0)
                i = d > 0 ? 0 : ids.length - 1
        }
        if (i < 0 || i >= ids.length)
            return
        asked = asked.concat([ids[i]])
        askedAt = nowTime
        NiriState.focusInOrder(ids[i])
    }

    Row {
        id: row
        height: root.height
        spacing: 0

        Item {
            id: slotArea
            width: root.naturalZone + root.k * (root.heldZone - root.naturalZone)
            height: 26
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                id: zone
                Component.onCompleted: ShellState.annotateButton("app", root.screenName, zone)
                width: slotArea.width
                height: 26
                radius: height / 2
                color: area.pressed ? Theme.pressed : (root.isOpen ? Theme.accentSoft : (area.containsMouse ? Theme.hover : "transparent"))
                Behavior on color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: Theme.durTone }
                }

                Row {
                    id: nameRow
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    Image {
                        visible: AppFocus.iconPath !== ""
                        anchors.verticalCenter: parent.verticalCenter
                        width: 15
                        height: 15
                        sourceSize: Qt.size(30, 30)
                        source: AppFocus.iconPath
                        fillMode: Image.PreserveAspectFit
                        smooth: true
                        mipmap: true
                        asynchronous: true
                    }
                    Text {
                        id: labelText
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(0, Math.min(implicitWidth, root.maxName,
                            slotArea.width - 16 - (AppFocus.iconPath !== "" ? 21 : 0)))
                        text: AppFocus.label
                        color: Theme.text
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        font.family: Paths.fontName
                        font.pixelSize: Theme.letter(13)
                        font.weight: Font.Bold
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    anchors.topMargin: -(Theme.barTopMargin + 4)
                    anchors.bottomMargin: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onContainsMouseChanged: {
                        if (containsMouse)
                            Sounds.playSound("hover")
                    }
                    onClicked: {

                        var p = root.mapToItem(null, 0, 0)
                        ShellState.pressApp(root.screenName, p.x)
                    }
                }
                Tooltip {
                    goal: zone
                    isHovered: area.containsMouse && root.hasWindow && !root.isOpen
                    label: AppFocus.title
                }
            }
        }

        Item {
            id: slotStrip
            width: root.slot(root.naturalStrip, root.heldStrip)
            height: 26
            anchors.verticalCenter: parent.verticalCenter
            Rectangle {
                id: strip
                x: 4
                visible: root.hasCapsule && (root.displayColumns || root.displayWidth)
                width: stripRow.width + 18
                height: 26
                anchors.verticalCenter: parent.verticalCenter
                radius: height / 2
                activeFocusOnTab: true

                property bool held: false
                color: held ? Theme.pressed : (stripHover.hovered ? Theme.hover : "transparent")
                scale: held && !Theme.reduceMotion ? 0.94 : 1
                Behavior on scale {
                    enabled: !Theme.reduceMotion
                    NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                }
                Behavior on color {
                    enabled: !Theme.reduceMotion
                    ColorAnimation { duration: Theme.durTone }
                }
                HoverHandler {
                    id: stripHover
                }

                Accessible.role: Accessible.Button
                Accessible.name: root.floats ? I18n.t("bar.floating")
                    : I18n.t("bar.column_of", { n: root.focusedIndex + 1, total: root.columnList.length, width: root.textWidth })
                Accessible.description: I18n.t("bar.columns_help")
                Accessible.onPressAction: strip.toggle()
                Accessible.onIncreaseAction: strip.boxWidth(1)
                Accessible.onDecreaseAction: strip.boxWidth(-1)

                function toggle() {
                    if (!root.floats)
                        NiriState.toggleWidthColumn()
                }
                function boxWidth(d) {
                    if (!root.floats)
                        NiriState.cycleWidthColumn(d)
                }

                Keys.onLeftPressed: root.neighbor(-1)
                Keys.onRightPressed: root.neighbor(1)
                Keys.onUpPressed: strip.boxWidth(1)
                Keys.onDownPressed: strip.boxWidth(-1)
                Keys.onReturnPressed: strip.toggle()
                Keys.onEnterPressed: strip.toggle()
                Keys.onSpacePressed: strip.toggle()

                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -(Theme.barTopMargin + 4)
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        var r = axes.receive(wheel)
                        if (r.boxWidth !== 0)
                            strip.boxWidth(r.boxWidth)
                        for (var i = 0; i < Math.abs(r.columnList); i++)
                            root.neighbor(r.columnList > 0 ? 1 : -1)
                    }
                }

                Row {
                    id: stripRow
                    x: 9
                    height: parent.height
                    spacing: 0

                    Item {
                        id: slotColumns
                        width: root.slot(root.naturalCols, root.heldColumns)
                        height: parent.height

                        Row {
                            id: columnRow
                            visible: root.displayColumns
                            spacing: root.gap
                            height: parent.height

                            Repeater {
                                id: segmentRepeater
                                model: root.displayColumns ? root.segments : []

                                delegate: Item {
                                    id: sec
                                    required property var modelData
                                    required property int index
                                    readonly property bool isColumn: modelData.kindName === "col"
                                    readonly property bool isFocused: isColumn && modelData.col.isFocused && !root.floats
                                    width: root.slot(modelData.slot, root.heldSegments[index] || 0)
                                    height: 26

                                    Component.onDestruction: strip.held = false

                                    Rectangle {
                                        visible: sec.isColumn
                                        anchors.centerIn: parent
                                        width: sec.modelData.boxWidth + 4
                                        height: 14
                                        radius: height / 2
                                        color: Theme.columnShine
                                        opacity: sec.isFocused ? 1 : 0
                                        Behavior on opacity {
                                            enabled: !Theme.reduceMotion
                                            NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                                        }
                                    }
                                    Rectangle {
                                        visible: sec.isColumn
                                        anchors.centerIn: parent
                                        width: sec.modelData.boxWidth
                                        height: 10
                                        radius: height / 2
                                        antialiasing: true
                                        color: sectionArea.containsMouse ? Theme.columnPaneHovered : Theme.columnPane
                                        border.width: 1
                                        border.color: Theme.columnBorder
                                        Behavior on color {
                                            enabled: !Theme.reduceMotion
                                            ColorAnimation { duration: Theme.durTone }
                                        }
                                        Rectangle {
                                            anchors.fill: parent
                                            radius: parent.radius
                                            opacity: sec.isFocused ? 1 : 0
                                            visible: opacity > 0
                                            border.width: 1
                                            border.color: Theme.columnGelBorder
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: Theme.mix(Theme.columnGel, Theme.glowWhite, 0.45) }
                                                GradientStop { position: 0.48; color: Theme.mix(Theme.columnGel, Theme.glowWhite, 0.10) }
                                                GradientStop { position: 0.52; color: Theme.columnGel }
                                                GradientStop { position: 1.0; color: Theme.mix(Theme.columnGel, Theme.glowWhite, 0.38) }
                                            }
                                            Behavior on opacity {
                                                enabled: !Theme.reduceMotion
                                                NumberAnimation { duration: Theme.durShort; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                                            }
                                            Rectangle {
                                                x: 2.5
                                                y: 1
                                                width: parent.width - 5
                                                height: 1
                                                radius: 0.5
                                                color: Theme.strongGlow
                                            }
                                        }
                                    }

                                    Row {
                                        visible: !sec.isColumn
                                        anchors.centerIn: parent
                                        spacing: 1.6
                                        Repeater {
                                            model: 2
                                            delegate: Rectangle {
                                                width: 2.2
                                                height: 2.2
                                                radius: 1.1
                                                antialiasing: true
                                                color: Theme.text
                                            }
                                        }
                                    }
                                    MouseArea {
                                        id: sectionArea
                                        anchors.fill: parent
                                        anchors.topMargin: -(Theme.barTopMargin + 4)

                                        anchors.leftMargin: -root.gap / 2
                                        anchors.rightMargin: -root.gap / 2
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onPressedChanged: strip.held = pressed
                                        onClicked: mouse => {
                                            if (sec.modelData.kindName === "more")
                                                NiriState.focusWindow(sec.modelData.targetValue)
                                            else if (sec.isFocused)
                                                NiriState.toggleWidthColumn()
                                            else
                                                NiriState.focusWindow(sec.modelData.col.windowId)
                                        }
                                    }
                                    Tooltip {
                                        goal: sec
                                        isHovered: sectionArea.containsMouse
                                        label: {
                                            var m = sec.modelData
                                            if (m.kindName === "more")
                                                return I18n.t("bar.more_" + (m.side === "left" ? "left" : "right")
                                                    + (m.overflow === 1 ? "_1" : ""), { n: m.overflow })
                                            if (sec.isFocused)
                                                return I18n.t("bar.width", { width: root.textWidth })
                                            return I18n.t(m.col.counter > 1 ? "bar.column_windows" : "bar.column",
                                                { n: m.idx + 1, width: m.col.ratio + " %", count: m.col.counter })
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        id: widthLabel
                        visible: root.displayWidth
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.textWidth
                        color: Theme.text
                        textFormat: Text.PlainText
                        font.family: Paths.fontName
                        font.pixelSize: Theme.letter(12)
                        font.weight: Font.DemiBold

                        MouseArea {
                            id: areaWidth
                            anchors.fill: parent
                            anchors.leftMargin: -5
                            anchors.rightMargin: -5
                            anchors.bottomMargin: -5
                            anchors.topMargin: -(Theme.barTopMargin + 4)
                            hoverEnabled: true
                            cursorShape: root.floats ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onPressedChanged: strip.held = pressed && !root.floats
                            onClicked: mouse => {
                                if (!root.floats)
                                    NiriState.toggleWidthColumn()
                            }
                        }
                        Tooltip {
                            goal: widthLabel
                            isHovered: areaWidth.containsMouse
                            label: root.floats ? I18n.t("bar.floating")
                                : I18n.t("bar.width", { width: root.textWidth })
                        }
                    }
                }

                FocusRing {
                    display: strip.activeFocus
                    cornerRadius: strip.radius
                }
            }
        }

        Row {
            id: buttons
            visible: root.hasCapsule
            anchors.verticalCenter: parent.verticalCenter
            leftPadding: 4
            spacing: 6

            ButtonCapsule {
                kindName: "minimizeBar"
                danger: false
                label: I18n.t("bar.minimize_window")
                tip: I18n.t("bar.minimize") + " · " + Shortcuts.comboOf("lucent-minimize")
                onIsOn: NiriState.minimizeCurrentWindow()
            }
            ButtonCapsule {
                kindName: "closeBar"
                danger: true
                debounce: 400
                label: I18n.t("bar.close_window")
                tip: I18n.t("bar.close") + " · " + Shortcuts.comboOf("close-window")
                onIsOn: NiriState.closeCurrentWindow()
            }
        }
    }

    component ButtonCapsule: Rectangle {
        id: button
        required property string kindName
        required property bool danger

        property int debounce: 0
        property real lastKeypress: 0
        required property string label
        required property string tip
        signal isOn

        readonly property bool live: bodyInput.containsMouse || activeFocus
        readonly property color gelDark: danger ? Theme.gelCloseDark : Theme.gelMinimizeDark
        readonly property color gelBright: danger ? Theme.gelCloseBright : Theme.gelMinimizeBright
        width: 32
        height: 26
        radius: height / 2
        activeFocusOnTab: true
        color: Theme.dropPane
        border.width: 1
        border.color: Theme.dropBorder
        scale: bodyInput.pressed && !Theme.reduceMotion ? 0.94 : 1
        Behavior on scale {
            enabled: !Theme.reduceMotion
            NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
        }

        Rectangle {
            x: 9
            y: 1
            width: parent.width - 18
            height: 1
            radius: 0.5
            color: Theme.glassBorder
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: height / 2
            color: Qt.alpha(button.gelBright, 0.32)
            opacity: button.live ? 1 : 0
            Behavior on opacity {
                enabled: !Theme.reduceMotion
                NumberAnimation { duration: Theme.durTone; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            opacity: button.live ? 1 : 0
            visible: opacity > 0
            border.width: 1
            border.color: Theme.night ? button.gelBright : button.gelDark
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.mix(button.gelDark, Theme.shadowBlack, bodyInput.pressed ? 0.30 : 0.14) }
                GradientStop { position: 0.68; color: button.gelDark }
                GradientStop { position: 1.0; color: button.gelBright }
            }
            Behavior on opacity {
                enabled: !Theme.reduceMotion
                NumberAnimation { duration: Theme.durTone; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }
            Rectangle {
                x: 8
                y: 2
                width: parent.width - 16
                height: 4
                radius: 2
                color: Theme.domeTop
            }
        }
        Accessible.role: Accessible.Button
        Accessible.name: label
        Accessible.description: tip
        Accessible.onPressAction: button.pushDown()
        Keys.onReturnPressed: button.pushDown()
        Keys.onEnterPressed: button.pushDown()
        Keys.onSpacePressed: button.pushDown()

        function pushDown() {
            var nowTime = Date.now()
            var bounce = debounce > 0 && nowTime - lastKeypress < debounce
            lastKeypress = nowTime
            if (bounce)
                return
            Sounds.playSound("toggle")
            isOn()
        }

        IcoGlyph {
            anchors.centerIn: parent
            width: 16
            height: 16
            kindName: button.kindName
            thickness: 2
            color: button.live ? Theme.onOrb : Theme.text
        }
        MouseArea {
            id: bodyInput
            anchors.fill: parent
            anchors.topMargin: -(Theme.barTopMargin + 4)
            anchors.bottomMargin: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: Sounds.playSound("hover")
            onClicked: button.pushDown()
        }
        Tooltip {
            goal: button
            isHovered: bodyInput.containsMouse
            label: button.tip
        }
        FocusRing {
            display: button.activeFocus
            cornerRadius: button.radius
        }
    }
}
