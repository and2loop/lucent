// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Item {
    id: card

    required property var notification
    property bool isHidden: false
    property bool noClicks: false
    readonly property bool critical: notification?.urgency === NotificationUrgency.Critical

    readonly property real durationMs: notification?.expireTimeout > 0 ? notification.expireTimeout
        : (notification?.urgency === NotificationUrgency.Low ? 5000 : 7000)
    readonly property bool motion: !Theme.reduceMotion

    readonly property var last: ({})
    function field(keyName, fallback) {
        if (notification)
            last[keyName] = notification[keyName] || fallback
        return last[keyName] ?? fallback
    }

    readonly property string appName: I18n.phrase(field("appName", I18n.t("notif.notice")))
    readonly property string heading: field("summary", "")

    readonly property string detailText: {
        var t = field("body", "")
        if (!tallyBack)
            return t
        var boxWidth = String(Math.ceil(tallyBack.deadline / 1000)).length
        return t.replace(/\d+(?:[.,]\d+)?(?= s$)/, String(remain).padStart(boxWidth, "\u2007"))
    }
    readonly property alias glass: glass

    readonly property var tallyBack: {
        var n = notification
        if (!n)
            return last.tallyBack ?? null
        var v = n.urgency === NotificationUrgency.Critical && n.appName === "Energy"
            ? String((n.hints || {})["x-lucent-suspends"] || "").match(/^(\d{12,14});(\d{3,6})$/) : null
        return last.tallyBack = v ? { until: Number(v[1]), deadline: Number(v[2]) } : null
    }
    readonly property bool hasLiquid: tallyBack !== null && !Theme.noShaders && !Theme.reduceTransparency

    property int remain: 0
    function measure() {
        remain = tallyBack ? Math.max(0, Math.ceil((tallyBack.until - Date.now()) / 1000)) : 0
    }
    function untilNextDigit() {
        return ((Math.round(tallyBack.until - Date.now()) % 1000) + 1000) % 1000 + 20
    }
    onTallyBackChanged: measure()
    Timer {
        id: clockTally
        running: card.remain > 0 && card.notification !== null && card.visible
        repeat: true
        onRunningChanged: {
            if (!running)
                return
            card.measure()
            interval = card.untilNextDigit()
        }
        onTriggered: {
            card.measure()
            if (card.remain > 0)
                interval = card.untilNextDigit()
        }
    }

    signal previousRequested()
    signal nextRequested()
    signal releaseFocus()
    function focusOn() {
        cardScope.forceActiveFocus()
    }

    Accessible.role: Accessible.Grouping
    Accessible.name: I18n.phrase(notification?.appName || I18n.t("notif.notice")) + ": " + (notification?.summary || I18n.t("notif.notification"))
    Accessible.description: (critical ? I18n.t("cal.critical") : "") + (notification?.body || "")

    readonly property var defaultAction: {
        var a = notification?.actions ?? []
        for (var i = 0; i < a.length; i++)
            if (a[i].identifier === "default")
                return a[i]
        return null
    }
    readonly property var visibleActions: {
        if (!notification)
            return last.actionList ?? []
        var a = notification.actions
        var r = []
        for (var i = 0; i < a.length; i++)
            if (a[i].identifier !== "default")
                r.push(a[i])
        return last.actionList = r
    }

    width: 320
    height: glass.height

    readonly property string picture: {
        var n = notification
        if (!n)
            return last.picture ?? ""
        return last.picture = imageOf(n)
    }
    function imageOf(n) {
        if (n.image)
            return n.image
        if (!n.appIcon)
            return ""
        if (n.appIcon.indexOf("/") === 0)
            return "file://" + n.appIcon
        if (n.appIcon.indexOf("://") > 0)
            return n.appIcon
        return Quickshell.iconPath(n.appIcon, true)
    }

    property real entry: 0
    property real outputName: 0
    readonly property real presence: entry * (1 - outputName)
    Component.onCompleted: {
        measure()
        if (!isHidden)
            entranceAnimation.start()
    }

    onIsHiddenChanged: if (!isHidden) entranceAnimation.restart()
    NumberAnimation {
        id: entranceAnimation
        target: card
        property: "entry"
        from: 0
        to: 1
        duration: card.motion ? Theme.durMedium : 0
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.curveExit
    }

    Timer {
        interval: 600000
        running: card.isHidden && !card.critical
        onTriggered: card.notification?.expire()
    }

    property real remaining: 1
    NumberAnimation {
        id: counter
        target: card
        property: "remaining"
        from: 1
        to: 0
        duration: card.durationMs
        running: !card.critical
        paused: running && (isHovered.hovered || card.isHidden || cardScope.activeFocus)
        onFinished: card.notification?.expire()
    }

    FocusScope {
        id: cardScope
        anchors.fill: parent
        Keys.onUpPressed: card.previousRequested()
        Keys.onDownPressed: card.nextRequested()
        Keys.onDeletePressed: card.notification?.dismiss()
        Keys.onEscapePressed: card.releaseFocus()
        Keys.onReturnPressed: {
            if (card.defaultAction)
                card.defaultAction.invoke()
        }
        Keys.onEnterPressed: {
            if (card.defaultAction)
                card.defaultAction.invoke()
        }

    Glass {
        alpha: Theme.menuOpacity
        id: glass
        elevation: 3
        cornerRadius: Theme.menuRadius
        width: parent.width
        height: columnIndex.implicitHeight + 11 + 12
        x: card.motion ? (1 - card.entry) * 24 + card.outputName * (card.width + 16) : 0
        opacity: card.presence

        HoverHandler {
            id: isHovered
        }

        Loader {
            active: card.hasLiquid
            anchors.fill: parent
            sourceComponent: LiquidBattery {
                until: card.tallyBack.until
                deadline: card.tallyBack.deadline
                cornerRadius: glass.cornerRadius
            }
        }

        Rectangle {
            visible: card.critical
            anchors.fill: parent
            radius: Theme.menuRadius
            color: "transparent"
            border.width: 1
            border.color: Theme.coral
        }

        Rectangle {
            anchors.fill: parent
            radius: Theme.menuRadius
            color: "transparent"
            border.width: 1
            border.color: Theme.aeroBlue
            opacity: 0
            Component.onCompleted: if (card.motion) halo.start()
            SequentialAnimation on opacity {
                id: halo
                running: false
                NumberAnimation { to: 0.85; duration: Theme.durTone }
                NumberAnimation { to: 0; duration: Theme.durLong; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
            }
        }

        Column {
            id: columnIndex
            x: 14
            y: 11
            width: parent.width - 28
            spacing: 4

            Item {
                width: parent.width
                height: 24
                Label {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - close.width - 8
                    kindName: "meta"
                    font.weight: Font.Bold
                    color: Theme.text
                    text: card.appName
                }
                Rectangle {
                    id: close
                    anchors.right: parent.right
                    anchors.rightMargin: -6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 24
                    height: 24
                    radius: 12
                    activeFocusOnTab: true
                    Keys.onReturnPressed: card.notification?.dismiss()
                    Keys.onEnterPressed: card.notification?.dismiss()
                    Keys.onSpacePressed: card.notification?.dismiss()
                    Accessible.role: Accessible.Button
                    Accessible.name: I18n.t("notif.close")
                    Accessible.focusable: true
                    Accessible.onPressAction: card.notification?.dismiss()
                    color: closeArea.pressed ? Theme.pressed : (closeArea.containsMouse || activeFocus ? Theme.hoverSoft : "transparent")
                    IcoGlyph {
                        anchors.centerIn: parent
                        kindName: "close"
                        width: 11
                        height: 11
                        thickness: 2.4
                        color: closeArea.containsMouse || close.activeFocus ? Theme.text : Theme.dimmed
                    }
                    MouseArea {
                        id: closeArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.notification?.dismiss()
                    }
                    FocusRing {
                        display: close.activeFocus
                        cornerRadius: close.radius
                        slack: 1
                    }
                }
            }

            Item {
                id: bodyText
                width: parent.width
                height: Math.max(photo.visible ? 36 : 0, texts.implicitHeight)
                focus: true
                activeFocusOnTab: card.defaultAction !== null
                Keys.onReturnPressed: if (card.defaultAction) card.defaultAction.invoke()
                Keys.onEnterPressed: if (card.defaultAction) card.defaultAction.invoke()
                Keys.onSpacePressed: if (card.defaultAction) card.defaultAction.invoke()
                Accessible.role: card.defaultAction ? Accessible.Button : Accessible.StaticText
                Accessible.name: (card.notification?.summary || "") + (card.notification?.body ? ". " + card.notification.body : "")
                Accessible.description: card.defaultAction ? I18n.t("notif.opens") : ""
                Accessible.focusable: card.defaultAction !== null
                Accessible.onPressAction: if (card.defaultAction) card.defaultAction.invoke()
                Rectangle {
                    visible: card.defaultAction !== null
                    anchors.fill: parent
                    anchors.margins: -4
                    radius: Theme.cardRadius
                    color: bodyArea.pressed ? Theme.pressed : (bodyArea.containsMouse || bodyText.activeFocus ? Theme.hoverSoft : "transparent")
                    Behavior on color {
                        enabled: card.motion
                        ColorAnimation { duration: Theme.durTone }
                    }
                }
                Image {
                    id: photo

                    visible: !card.hasLiquid && card.picture !== "" && status !== Image.Error
                    width: 36
                    height: 36
                    sourceSize: Qt.size(72, 72)
                    source: card.picture
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    mipmap: true
                    asynchronous: true
                }
                Column {
                    id: texts
                    x: photo.visible ? 48 : 0
                    width: parent.width - x
                    spacing: 2
                    Label {
                        width: parent.width
                        visible: text !== ""
                        font.weight: Font.Bold
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        text: card.heading
                    }
                    Label {
                        width: parent.width
                        visible: text !== ""

                        color: Theme.text
                        font.weight: card.hasLiquid ? Font.DemiBold : Font.Normal
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        lineHeight: 1.08
                        font.features: card.tallyBack ? ({ "tnum": 1 }) : ({})
                        text: card.detailText
                    }
                }
                MouseArea {
                    id: bodyArea
                    enabled: card.defaultAction !== null
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (!card.noClicks) card.defaultAction?.invoke()
                }
                FocusRing {
                    display: bodyText.activeFocus && card.defaultAction !== null
                    cornerRadius: Theme.cardRadius
                    slack: 4
                }
            }

            Flow {
                visible: card.visibleActions.length > 0
                width: parent.width
                spacing: 6
                topPadding: 4
                Repeater {
                    model: card.visibleActions
                    ButtonPill {
                        required property var modelData
                        label: modelData?.text ?? ""
                        onPressed: if (!card.noClicks) modelData?.invoke()
                    }
                }
            }

            Item {
                visible: !card.critical
                width: parent.width
                height: 8
                Rectangle {
                    y: 5
                    width: parent.width
                    height: 2
                    radius: 1
                    color: Theme.tooltip
                    Rectangle {
                        width: parent.width * card.remaining
                        height: 2
                        radius: 1
                        color: Theme.indicator
                    }
                }
            }
        }
    }
    }
}
