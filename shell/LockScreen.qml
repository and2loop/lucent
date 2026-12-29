// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Widgets

// One lock surface per screen. State (typed text, PAM, errors) lives in ctx,
// shared by all screens; this file only draws it.
Item {
    id: root

    required property var ctx
    property string outputName: ""

    readonly property bool night: Theme.night
    readonly property bool motion: !Theme.reduceMotion
    readonly property bool isActive: !ctx.rest || ctx.keyName.length > 0 || ctx.checking

    readonly property color ink: Theme.lockscreenInk
    readonly property color softInk: Theme.lockscreenInkSoft
    readonly property color shadowText: Theme.lockscreenTextShadow
    readonly property color coralText: Theme.coralText
    readonly property real unit: Math.max(0.75, Math.min(1.25, height / 1080))

    property real entry: motion ? 0 : 1
    Component.onCompleted: {
        if (motion)
            entranceAnimation.start()
        entryKey.forceActiveFocus()
        ctx.views.push(root)
    }
    Component.onDestruction: {
        var i = ctx.views.indexOf(root)
        if (i >= 0)
            ctx.views.splice(i, 1)
    }

    // Grabs the content without the password field, for the unlock transition.
    // isReady is always called, with an empty url if the grab could not start.
    function photograph(isReady) {
        var center = field.mapToItem(root, field.width / 2, field.height / 2)
        var boxWidth = field.width, boxHeight = field.height
        field.visible = false
        var asked = content.grabToImage(function (photo) {
            isReady(root.outputName, { url: photo.url, picture: photo, x: center.x, y: center.y, boxWidth: boxWidth, boxHeight: boxHeight })
        })
        if (!asked)
            isReady(root.outputName, { url: "", x: center.x, y: center.y, boxWidth: boxWidth, boxHeight: boxHeight })
    }
    NumberAnimation {
        id: entranceAnimation
        target: root
        property: "entry"
        to: 1
        duration: 560
        easing.type: Easing.OutCubic
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    WallpaperSteam {
        id: steam
        anchors.fill: parent
    }
    ClockVeil {
        id: veil
        picture: steam.picture
        night: root.night
        unit: root.unit
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.32 - height / 2
    }

    property point pointer: Qt.point(-1, -1)
    HoverHandler {
        onPointChanged: {
            var p = point.scenePosition
            if (!hovered || (p.x === root.pointer.x && p.y === root.pointer.y))
                return
            root.pointer = Qt.point(p.x, p.y)
            root.ctx.activity()
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onPressed: {
            root.ctx.activity()
            entryKey.forceActiveFocus()
        }
    }

    Item {
        id: content
        anchors.fill: parent

        Column {
            id: clockColumn
            x: (parent.width - width) / 2
            y: root.height * 0.15 + (1 - root.entry) * 14
            opacity: root.entry
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.shadowText
                shadowBlur: 0.55
                shadowVerticalOffset: 1
                shadowHorizontalOffset: 0
            }

            Text {
                x: (parent.width - width) / 2
                text: Theme.clockText(clock.date)
                color: root.ink
                font.family: Paths.fontName
                font.pixelSize: Math.round(132 * root.unit)
                font.weight: Font.Light
                font.letterSpacing: -2.5 * root.unit
                font.features: { "tnum": 1 }
            }
            Text {
                x: (parent.width - width) / 2
                text: {
                    var t = clock.date.toLocaleDateString(Qt.locale(I18n.language === "es" ? "es_ES" : "en_GB"), I18n.language === "es" ? "dddd, d 'de' MMMM" : "dddd, d MMMM")
                    return t.charAt(0).toUpperCase() + t.slice(1)
                }
                color: Theme.mix(Theme.lockscreenDate, root.ink, veil.need)
                font.family: Paths.fontName
                font.pixelSize: Math.round(21 * root.unit * Theme.textScale)
                font.weight: Font.Normal
            }
        }

        Row {
            id: indicators
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.topMargin: 22
            anchors.rightMargin: 28
            spacing: 14
            opacity: root.entry * (root.isActive ? 0.9 : 0)
            Behavior on opacity {
                enabled: root.motion
                NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: root.shadowText
                shadowBlur: 0.5
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.ctx.distribution !== ""
                text: root.ctx.distribution
                color: root.ink
                font.family: Paths.fontName
                font.pixelSize: Theme.letter(13)
                font.weight: Font.DemiBold
            }
            IcoNet {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.ctx.networkLevel >= 0
                level: Math.max(0, root.ctx.networkLevel)
                color: root.ink
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.ctx.batteryInfo >= 0
                spacing: 5
                IcoBattery {
                    anchors.verticalCenter: parent.verticalCenter
                    percent: root.ctx.batteryInfo
                    charging: root.ctx.charging
                    pluggedIn: root.ctx.pluggedIn
                    color: root.ink
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.ctx.batteryInfo + " %"
                    color: root.ink
                    font.family: Paths.fontName
                    font.pixelSize: Theme.letter(13)
                    font.weight: Font.DemiBold
                }
            }
        }

        Column {
            id: user
            x: (parent.width - width) / 2
            y: Math.round(root.height * 0.42 + (1 - root.entry) * 16)
            spacing: 10 * root.unit

            opacity: root.entry * (root.isActive ? 1 : 0)
            Behavior on opacity {
                enabled: root.motion
                NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }

            Item {
                x: (parent.width - width) / 2
                width: 64 * root.unit
                height: width

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -5
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.aeroBlue
                    opacity: root.ctx.keyName.length > 0 || root.ctx.checking ? 0.45 : 0
                    Behavior on opacity {
                        enabled: root.motion
                        NumberAnimation { duration: 300 }
                    }
                }
                ClippingRectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    DefaultAvatar {
                        anchors.fill: parent
                        visible: lockPhoto.status !== Image.Ready
                    }
                    Image {
                        id: lockPhoto
                        anchors.fill: parent
                        source: Paths.avatar !== "" ? "file://" + Paths.avatar : ""
                        sourceSize.width: width * 2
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

            Text {
                x: (parent.width - width) / 2
                text: Paths.fullName
                color: Theme.lockscreenName
                font.family: Paths.fontName
                font.pixelSize: Math.round(17 * root.unit * Theme.textScale)
                font.weight: Font.DemiBold
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: root.shadowText
                    shadowBlur: 0.5
                    shadowVerticalOffset: 1
                }
            }

            Item {
                width: 1
                height: 2 * root.unit
            }

            Item {
                id: field
                x: (parent.width - width) / 2
                width: 280 * root.unit
                height: 38 * root.unit
                property real jolt: 0
                property real pulse: 0
                property real alertError: 0
                transform: Translate { x: field.jolt }

                readonly property bool isHovered: fieldArea.containsMouse && root.isActive
                readonly property bool pressed: fieldArea.pressed && root.isActive
                readonly property bool hasCursor: entryKey.activeFocus && root.isActive
                    && !root.ctx.checking && !root.ctx.exiting

                scale: pressed && root.motion ? 0.985 : 1
                Behavior on scale {
                    enabled: root.motion
                    NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                }
                function playSound() {
                    cursorKey.flare()
                    if (root.motion)
                        pulseAnimation.restart()
                }

                Connections {
                    target: root.ctx
                    function onKeycapRevisionChanged() {
                        cursorKey.flare()
                        if (root.motion)
                            pulseAnimation.restart()
                    }
                    function onErrorCountChanged() {
                        errorAnimation.restart()
                        if (root.motion)
                            joltAnimation.restart()
                    }
                    function onKeyNameChanged() {
                        if (entryKey.text !== root.ctx.keyName)
                            entryKey.text = root.ctx.keyName
                    }
                }
                NumberAnimation {
                    id: pulseAnimation
                    target: field
                    property: "pulse"
                    from: 0.8
                    to: 0
                    duration: 340
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    id: errorAnimation
                    target: field
                    property: "alertError"
                    from: 1
                    to: 0
                    duration: 1400
                    easing.type: Easing.InQuad
                }
                SequentialAnimation {
                    // Horizontal shake of the field on a wrong password.
                    id: joltAnimation
                    NumberAnimation { target: field; property: "jolt"; to: -12; duration: 45; easing.type: Easing.OutQuad }
                    NumberAnimation { target: field; property: "jolt"; to: 10; duration: 70; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: field; property: "jolt"; to: -6; duration: 65; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: field; property: "jolt"; to: 4; duration: 60; easing.type: Easing.InOutQuad }
                    NumberAnimation { target: field; property: "jolt"; to: 0; duration: 55; easing.type: Easing.OutQuad }
                }

                Glass {
                    anchors.fill: parent
                    cornerRadius: height / 2
                    elevation: 3
                    revive: false
                    shadowScale: 0.7
                    alpha: Theme.menuOpacity
                }

                Rectangle {
                    anchors.fill: parent
                    radius: height / 2
                    color: Theme.lockscreenField
                    border.width: Math.max(1, Math.round(1.5 * root.unit))
                    border.color: Theme.lockscreenFieldEdge
                }

                TextInput {
                    id: entryKey
                    anchors.fill: parent
                    opacity: 0
                    echoMode: TextInput.Password
                    cursorVisible: false
                    readOnly: root.ctx.checking || root.ctx.exiting
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    focus: true

                    Accessible.role: Accessible.EditableText
                    Accessible.name: I18n.t("lock.password_for", { name: Paths.fullName })
                    Accessible.passwordEdit: true
                    Accessible.focusable: true
                    Accessible.description: root.ctx.checking ? I18n.t("lock.checking") : (root.ctx.noticeMsg !== "" ? root.ctx.noticeMsg : "")
                    onTextChanged: {
                        if (text !== root.ctx.keyName) {
                            root.ctx.keyName = text
                            root.ctx.typing()
                        }
                    }
                    Keys.onPressed: event => {
                        root.ctx.activity()
                        if (event.key === Qt.Key_Escape) {
                            root.ctx.keyName = ""
                            event.accepted = true
                        } else {
                            event.accepted = false
                        }
                    }
                    Keys.onReturnPressed: root.ctx.dispatch()
                    Keys.onEnterPressed: root.ctx.dispatch()
                }

                MouseArea {
                    id: fieldArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: root.isActive ? Qt.IBeamCursor : Qt.ArrowCursor
                    onPressed: {
                        var awake = root.isActive
                        root.ctx.activity()
                        entryKey.forceActiveFocus()
                        if (awake)
                            field.playSound()
                    }
                }

                Item {
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: field.pressed ? Theme.accentSoft
                            : (field.isHovered ? Theme.hoverSoft : "transparent")
                        Behavior on color {
                            enabled: root.motion
                            ColorAnimation { duration: Theme.durTone }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.indicator
                        opacity: Math.min(1, field.pulse
                            + (field.pressed ? 0.85 : 0)
                            + (entryKey.activeFocus && root.ctx.keyName.length > 0 ? (Theme.night ? 0.55 : 1)
                                : (field.isHovered ? 0.4 : 0)))
                        Behavior on opacity {
                            enabled: root.motion
                            NumberAnimation { duration: Theme.durMedium }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Qt.alpha(Theme.coral, 0.9)
                        opacity: field.alertError
                    }

                    Text {
                        anchors.left: parent.left
                        anchors.leftMargin: 18 * root.unit
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.ctx.keyName.length === 0
                        text: root.ctx.exiting ? I18n.t("lock.welcome") : (root.ctx.checking ? I18n.t("lock.checking") : I18n.t("net.password"))
                        color: Theme.dimmed
                        font.family: Paths.fontName
                        font.pixelSize: Math.max(12, Math.round(15 * root.unit * Theme.textScale))
                    }

                    Row {
                        id: dotRow
                        readonly property int directLimit: 14
                        readonly property bool overflows: root.ctx.keyName.length > directLimit
                        readonly property int shown: overflows ? (directLimit - 1) : root.ctx.keyName.length
                        anchors.left: parent.left
                        anchors.leftMargin: 18 * root.unit
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 7 * root.unit

                        Text {
                            visible: dotRow.overflows
                            anchors.verticalCenter: parent.verticalCenter
                            text: "+"
                            color: Theme.dimmed
                            opacity: root.ctx.checking ? 0.4 : 0.85
                            font.family: Paths.fontName
                            font.pixelSize: Math.max(12, Math.round(13 * root.unit * Theme.textScale))
                            font.weight: Font.Bold
                        }

                        Repeater {
                            id: dotRepeater
                            model: dotRow.shown
                            delegate: Rectangle {
                                id: dot
                                required property int index
                                width: 8 * root.unit
                                height: width
                                radius: width / 2
                                color: Theme.text
                                opacity: root.ctx.checking ? 0.4 : 0.96
                                property real fall: root.motion ? 1 : 0
                                transform: Translate { y: -7 * dot.fall }
                                scale: 1 - 0.6 * dot.fall
                                Component.onCompleted: {
                                    if (root.motion)
                                        fallAnimation.start()
                                }
                                Connections {
                                    target: root.ctx
                                    function onKeycapRevisionChanged() {
                                        if (root.motion && dotRow.overflows && dot.index === dotRow.shown - 1) {
                                            dot.fall = 0.75
                                            fallAnimation.restart()
                                        }
                                    }
                                }
                                NumberAnimation {
                                    id: fallAnimation
                                    target: dot
                                    property: "fall"
                                    to: 0
                                    duration: Theme.durTap
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: Theme.curveExit
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: cursorKey
                        readonly property int n: dotRow.shown
                        x: n > 0 ? dotRow.x + dotRow.width + 5 * root.unit : 12 * root.unit
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(2, Math.round(2 * root.unit))
                        height: Math.round(18 * root.unit)
                        radius: width / 2
                        color: Theme.text
                        property bool isOn: true
                        property int blinks: 0
                        visible: field.hasCursor && isOn
                        function flare() {
                            isOn = true
                            blinks = 0
                            if (root.motion && field.hasCursor)
                                blink.restart()
                        }
                        Timer {
                            id: blink
                            interval: 530
                            repeat: true
                            running: false
                            onTriggered: {
                                if (++cursorKey.blinks >= 19 || !field.hasCursor) {
                                    cursorKey.isOn = true
                                    stop()
                                } else {
                                    cursorKey.isOn = !cursorKey.isOn
                                }
                            }
                        }
                        Connections {
                            target: field
                            function onHasCursorChanged() {
                                if (field.hasCursor)
                                    cursorKey.flare()
                                else
                                    blink.stop()
                            }
                        }
                        Component.onCompleted: flare()
                    }

                    Rectangle {
                        id: sendButton
                        anchors.right: parent.right
                        anchors.rightMargin: 5 * root.unit
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(24, Math.round(28 * root.unit))
                        height: width
                        radius: width / 2
                        readonly property bool seen: root.ctx.keyName.length > 0 || root.ctx.checking
                        Accessible.role: Accessible.Button
                        Accessible.name: I18n.t("lock.unlock")
                        Accessible.onPressAction: root.ctx.dispatch()
                        opacity: seen ? 1 : 0

                        scale: root.motion ? (seen ? 1 : 0.6) * (sendArea.pressed ? 0.92 : 1) : 1
                        Behavior on scale {
                            enabled: root.motion
                            NumberAnimation { duration: 160; easing.type: Easing.OutBack }
                        }
                        Behavior on opacity {
                            enabled: root.motion
                            NumberAnimation { duration: 160 }
                        }
                        color: "transparent"
                        Relief {
                            anchors.fill: parent
                            radius: parent.radius
                            isOn: true
                            isHovered: sendArea.containsMouse
                            sunken: sendArea.pressed
                        }
                        IcoGlyph {
                            anchors.centerIn: parent
                            visible: !root.ctx.checking
                            kindName: "arrowRight"
                            width: Math.round(15 * root.unit * Theme.textScale)
                            height: width
                            thickness: 2.3
                            color: Theme.textOnAccent
                        }
                        Rectangle {
                            id: spin
                            anchors.centerIn: parent
                            visible: root.ctx.checking
                            width: parent.width * 0.5
                            height: width
                            radius: width / 2
                            color: "transparent"
                            border.width: 2
                            border.color: Qt.alpha(Theme.textOnAccent, 0.35)
                            Rectangle {
                                width: 2
                                height: parent.height / 2
                                x: parent.width / 2 - 1
                                color: Theme.textOnAccent
                            }

                            readonly property bool spinning: spinAnimation.running
                            RotationAnimator on rotation {
                                id: spinAnimation
                                running: spin.visible && root.motion
                                from: 0
                                to: 360
                                duration: 800
                                loops: Animation.Infinite
                            }
                        }
                        MouseArea {
                            id: sendArea
                            anchors.fill: parent
                            enabled: root.isActive && sendButton.seen
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked: root.ctx.dispatch()
                        }
                    }
                }
            }

            Item {
                id: noticeGap
                x: (parent.width - width) / 2
                width: Math.max(1, noticeChip.width)
                height: 28 * root.unit
                readonly property bool hasError: root.ctx.noticeMsg !== ""
                readonly property string text: hasError ? root.ctx.noticeMsg : (root.ctx.uppercase ? I18n.t("lock.caps") : "")

                Rectangle {
                    id: noticeChip
                    readonly property bool isNoticeChip: true
                    readonly property bool error: noticeGap.hasError
                    readonly property string text: noticeGap.text
                    anchors.centerIn: parent
                    width: noticeRow.implicitWidth + 24 * root.unit
                    height: 26 * root.unit
                    radius: height / 2
                    color: "transparent"
                    Accessible.role: Accessible.AlertMessage
                    Accessible.name: text
                    Glass {
                        anchors.fill: parent
                        cornerRadius: height / 2
                        elevation: 1
                        revive: false
                        hasShadow: false
                        alpha: Theme.menuOpacity
                    }
                    opacity: text !== "" ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity {
                        enabled: root.motion
                        NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
                    }

                    Row {
                        id: noticeRow
                        anchors.centerIn: parent
                        spacing: 7 * root.unit

                        Rectangle {
                            visible: noticeChip.error
                            anchors.verticalCenter: parent.verticalCenter
                            width: 7 * root.unit
                            height: width
                            radius: width / 2
                            color: Theme.coral
                        }

                        Shape {
                            visible: !noticeChip.error && noticeChip.text !== ""
                            anchors.verticalCenter: parent.verticalCenter
                            width: 12 * root.unit
                            height: 12 * root.unit
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                scale: Qt.size(root.unit, root.unit)
                                strokeColor: Theme.amber
                                strokeWidth: 1.8
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M6 1.5 L10.5 6.5 L8 6.5 L8 9 L4 9 L4 6.5 L1.5 6.5 Z M4 11.2 L8 11.2" }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: noticeChip.text
                            color: Theme.text
                            textFormat: Text.PlainText
                            font.family: Paths.fontName
                            font.pixelSize: Math.max(12, Math.round(13 * root.unit * Theme.textScale))
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        Loader {
            x: (parent.width - width) / 2
            y: parent.height - height - 26
            Component.onCompleted: setSource("MprisLockscreen.qml", { screenName: root })
        }

        Row {
            id: sessionRow
            x: parent.width - width - 28
            y: parent.height - height - 26
            spacing: 6

            enabled: root.isActive && !root.ctx.exiting
            opacity: root.entry * (root.isActive ? 1 : 0)
            Behavior on opacity {
                enabled: root.motion
                NumberAnimation { duration: Theme.durMedium; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }

            property string pending: ""
            property real pendingFrom: 0
            property string over: ""
            Timer {
                id: pendingExpiry
                interval: 4000
                onTriggered: sessionRow.pending = ""
            }

            Text {
                id: sessionLabel
                anchors.verticalCenter: parent.verticalCenter
                rightPadding: 6
                readonly property var names: ({ suspend: I18n.t("session.suspend"), restart: I18n.t("session.restart"), shutdown: I18n.t("session.shut_down") })
                text: sessionRow.pending === "restart" ? I18n.t("session.conf_restart")
                    : (sessionRow.pending === "shutdown" ? I18n.t("session.conf_poweroff")
                    : (names[sessionRow.over] || ""))
                color: sessionRow.pending !== "" ? root.coralText : root.ink
                opacity: text !== "" ? 0.95 : 0
                font.family: Paths.fontName
                font.pixelSize: Theme.letter(13)
                font.weight: Font.DemiBold
                Behavior on opacity {
                    enabled: root.motion
                    NumberAnimation { duration: 160 }
                }
                layer.enabled: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: root.shadowText
                    shadowBlur: 0.5
                }
            }

            Repeater {
                model: [
                    { kindName: "suspend", confirm: false, actionName: "suspend" },
                    { kindName: "restart", confirm: true, actionName: "reboot" },
                    { kindName: "shutdown", confirm: true, actionName: "poweroff" }
                ]
                delegate: Item {
                    id: option
                    required property var modelData
                    readonly property bool asking: sessionRow.pending === modelData.kindName
                    Accessible.role: Accessible.Button
                    Accessible.name: sessionLabel.names[modelData.kindName]
                    Accessible.description: asking ? sessionLabel.text : (modelData.confirm ? I18n.t("session.two_steps") : "")
                    width: 36
                    height: 36

                    Item {
                        id: halo
                        anchors.fill: parent
                        visible: opacity > 0.01
                        opacity: zone.containsMouse || option.asking ? 1 : 0
                        scale: zone.pressed && root.motion ? 0.92 : 1
                        Behavior on opacity {
                            enabled: root.motion
                            NumberAnimation { duration: Theme.durTone }
                        }
                        Glass {
                            anchors.fill: parent
                            cornerRadius: width / 2
                            revive: false
                            hasShadow: false
                            alpha: Theme.menuOpacity
                        }
                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            visible: option.asking
                            color: Qt.alpha(Theme.coral, 0.18)
                            border.width: 1
                            border.color: Theme.coral
                        }
                    }
                    IcoSession {
                        anchors.centerIn: parent
                        width: 19
                        height: 19
                        kindName: option.modelData.kindName
                        color: option.asking ? root.coralText : (zone.containsMouse ? Theme.text : root.ink)
                        opacity: zone.containsMouse || option.asking ? 1 : 0.78
                        layer.enabled: halo.opacity === 0
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: root.shadowText
                            shadowBlur: 0.5
                        }
                    }
                    MouseArea {
                        id: zone
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: {
                            if (containsMouse)
                                sessionRow.over = option.modelData.kindName
                            else if (sessionRow.over === option.modelData.kindName)
                                sessionRow.over = ""
                        }
                        onClicked: {
                            root.ctx.activity()
                            var d = option.modelData
                            if (d.confirm && sessionRow.pending !== d.kindName) {
                                sessionRow.pending = d.kindName
                                sessionRow.pendingFrom = Date.now()
                                pendingExpiry.restart()
                                return
                            }
                            if (d.confirm && Date.now() - sessionRow.pendingFrom < 400)
                                return
                            sessionRow.pending = ""
                            Quickshell.execDetached([Paths.systemctl, d.actionName])
                        }
                    }
                }
            }
        }
    }
}
