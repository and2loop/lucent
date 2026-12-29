// SPDX-License-Identifier: GPL-3.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes

Item {
    id: root

    width: 1920
    height: 1080

    readonly property string fontUI: (typeof config !== "undefined" && config && config.fontName)
        ? String(config.fontName) : "Source Sans 3"

    readonly property bool isSpanish: (typeof config !== "undefined" && config && config.language !== undefined)
        && String(config.language).trim() === "es"
    function txt(en, es) { return isSpanish ? es : en }
    // clockFormat in theme.conf: auto (what the system locale uses), 12h or 24h.
    readonly property bool twelveHours: {
        var wanted = (typeof config !== "undefined" && config && config.clockFormat) ? String(config.clockFormat).trim() : "auto"
        return wanted === "12h" || (wanted !== "24h" && Qt.locale().timeFormat(Locale.ShortFormat).toLowerCase().indexOf("ap") >= 0)
    }
    readonly property int dayStartHour: (typeof config !== "undefined" && config && config.dayStartHour !== undefined)
        ? Number(config.dayStartHour) : 8
    readonly property int nightStartHour: (typeof config !== "undefined" && config && config.nightStartHour !== undefined)
        ? Number(config.nightStartHour) : 20
    readonly property string dayWallpaper: (typeof config !== "undefined" && config && config.dayWallpaper)
        ? String(config.dayWallpaper) : ""
    readonly property string nightWallpaper: (typeof config !== "undefined" && config && config.nightWallpaper)
        ? String(config.nightWallpaper) : ""
    readonly property string fallbackAvatar: (typeof config !== "undefined" && config && config.avatarFallback)
        ? String(config.avatarFallback) : ""

    function fileUrl(path) {
        if (!path)
            return ""
        var s = String(path).trim()
        if (s === "")
            return ""
        if (s.indexOf("file://") === 0 || s.indexOf("qrc:") === 0 || s.indexOf("image://") === 0)
            return s
        if (s.charAt(0) === "/")
            return "file://" + s
        return s
    }

    property date nowTime: new Date()
    readonly property bool night: {
        var h = nowTime.getHours()
        return !(h >= dayStartHour && h < nightStartHour)
    }
    Timer {
        interval: 10000
        running: true
        repeat: true
        onTriggered: root.nowTime = new Date()
    }

    readonly property bool lockCaps: (typeof keyboard !== "undefined" && keyboard && keyboard.capsLock !== undefined && Boolean(keyboard.capsLock))

    Binding { target: Theme; property: "night"; value: root.night }
    readonly property color ink: Theme.lockscreenInk
    readonly property color shadowText: Theme.lockscreenTextShadow
    readonly property real unit: Math.max(0.75, Math.min(1.25, height / 1080))

    property string keyName: ""
    property bool checking: false
    property bool exiting: false
    property string noticeError: ""
    property string noticeInfo: ""
    property bool sessionMenuOpen: false
    property bool userMenuOpen: false
    readonly property int userCount: (typeof userModel !== "undefined" && userModel && userModel.count !== undefined)
        ? Number(userModel.count) : 0
    readonly property int sessionCount: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.count !== undefined)
        ? Number(sessionModel.count) : 0
    property int userIndex: {
        if (typeof userModel !== "undefined" && userModel && userModel.lastIndex >= 0 && userModel.lastIndex < userCount)
            return userModel.lastIndex
        return 0
    }
    property int sessionIndex: {
        if (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0 && sessionModel.lastIndex < sessionCount)
            return sessionModel.lastIndex
        return 0
    }
    readonly property int validUserIndex: (userCount > 0 && userIndex >= 0 && userIndex < userCount)
        ? userIndex : 0
    readonly property int validSessionIndex: (sessionCount > 0 && sessionIndex >= 0 && sessionIndex < sessionCount)
        ? sessionIndex : 0
    readonly property bool hasSeveralUsers: userCount > 1

    readonly property var activeUserItem: (usersEntries.count > 0 && validUserIndex < usersEntries.count)
        ? usersEntries.itemAt(validUserIndex) : (usersEntries.count > 0 ? usersEntries.itemAt(0) : null)
    readonly property string userLogin: activeUserItem ? String(activeUserItem.login)
        : ((typeof userModel !== "undefined" && userModel && userModel.lastUser) ? String(userModel.lastUser) : "")
    readonly property string userName: {
        if (activeUserItem && String(activeUserItem.fullName) !== "")
            return String(activeUserItem.fullName)
        if (userLogin !== "")
            return userLogin
        return root.txt("User", "Usuario")
    }
    readonly property string userIcon: activeUserItem ? String(activeUserItem.iconName) : ""
    readonly property string userInitial: userName.length > 0 ? userName.charAt(0).toUpperCase() : "U"

    readonly property var activeSessionItem: (sessionsEntries.count > 0 && validSessionIndex < sessionsEntries.count)
        ? sessionsEntries.itemAt(validSessionIndex) : (sessionsEntries.count > 0 ? sessionsEntries.itemAt(0) : null)
    readonly property string sessionName: activeSessionItem ? String(activeSessionItem.label) : root.txt("Session", "Sesión")

    readonly property bool allowSuspend: (typeof sddm !== "undefined" && sddm && sddm.canSuspend !== undefined) ? Boolean(sddm.canSuspend) : false
    readonly property bool canRestart: (typeof sddm !== "undefined" && sddm && sddm.canReboot !== undefined) ? Boolean(sddm.canReboot) : false
    readonly property bool canPoweroff: (typeof sddm !== "undefined" && sddm && sddm.canPowerOff !== undefined) ? Boolean(sddm.canPowerOff) : false

    property real entry: 0
    Component.onCompleted: {
        entranceAnimation.start()
        entryKey.forceActiveFocus()
    }
    NumberAnimation {
        id: entranceAnimation
        target: root
        property: "entry"
        to: 1
        duration: 520
        easing.type: Easing.OutCubic
    }

    Item {
        visible: false
        Repeater {
            id: usersEntries
            model: (typeof userModel !== "undefined") ? userModel : null
            delegate: Item {
                required property string name
                required property string realName
                required property string icon
                readonly property string login: name
                readonly property string fullName: realName
                readonly property string iconName: icon
            }
        }
        Repeater {
            id: sessionsEntries
            model: (typeof sessionModel !== "undefined") ? sessionModel : null
            delegate: Item {
                required property string name
                readonly property string label: name
            }
        }
    }

    function pickUser(idx) {
        if (userCount <= 0)
            return
        var isClean = (idx >= 0 && idx < userCount) ? idx : 0
        userIndex = isClean
        keyName = ""
        entryKey.text = ""
        noticeError = ""
        noticeInfo = ""
        userMenuOpen = false
        entryKey.forceActiveFocus()
    }

    function dispatch() {
        if (checking || exiting || userLogin === "")
            return
        noticeError = ""
        noticeInfo = ""
        checking = true
        if (typeof sddm !== "undefined" && sddm)
            sddm.login(userLogin, keyName, validSessionIndex)
    }

    function closeMenus() {
        sessionMenuOpen = false
        userMenuOpen = false
    }

    function cancelDismiss() {
        if (sessionMenuOpen || userMenuOpen) {
            closeMenus()
            entryKey.forceActiveFocus()
            return true
        }
        if (powerRow.pending !== "") {
            powerRow.cancelPending()
            entryKey.forceActiveFocus()
            return true
        }
        if (keyName.length > 0 || noticeError !== "" || noticeInfo !== "") {
            keyName = ""
            entryKey.text = ""
            noticeError = ""
            noticeInfo = ""
            return true
        }
        return false
    }

    Connections {
        target: (typeof sddm !== "undefined") ? sddm : null
        function onLoginFailed() {
            root.checking = false
            root.noticeError = root.txt("Wrong password", "Contraseña incorrecta")
            root.keyName = ""
            entryKey.text = ""
            errorAnimation.restart()
            joltAnimation.restart()
            entryKey.forceActiveFocus()
        }
        function onLoginSucceeded() {
            root.keyName = ""
            entryKey.text = ""
            root.checking = false
            root.exiting = true
            root.noticeError = ""
            root.noticeInfo = ""
        }
        function onInformationMessage(message) {
            var text = String(message || "").trim()
            if (text !== "")
                root.noticeInfo = text
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.lockscreenBackdrop }
            GradientStop { position: 1.0; color: Theme.waterBottom }
        }
    }

    Image {
        id: wallpaper
        anchors.fill: parent
        source: root.fileUrl(root.night ? root.nightWallpaper : root.dayWallpaper)
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: Math.max(1, Math.round(root.width))
        asynchronous: false
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: wallpaper
        visible: wallpaper.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: root.exiting ? 0 : 0.38
        saturation: 0.08
        Behavior on blur {
            NumberAnimation { duration: 480; easing.type: Easing.OutCubic }
        }
    }

    Image {
        id: small
        width: Math.max(1, Math.round(root.width / 4))
        height: Math.max(1, Math.round(root.height / 4))
        source: wallpaper.source
        fillMode: Image.PreserveAspectCrop
        sourceSize.width: width
        visible: false
    }
    MultiEffect {
        id: blurry
        width: small.width
        height: small.height
        source: small
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 32
        blur: 1
        saturation: 0.08
        visible: false
    }
    ShaderEffectSource { id: crispTexture; sourceItem: wallpaper; visible: false }
    ShaderEffectSource { id: blurryTexture; sourceItem: blurry; visible: false }
    ShaderEffect {
        id: steam
        anchors.fill: parent
        visible: wallpaper.status === Image.Ready && opacity > 0
        opacity: root.exiting ? 0 : 1
        property var crisp: crispTexture
        property var blurry: blurryTexture
        property real progress
        property real night: root.night ? 1 : 0
        property size sizePx: Qt.size(width, height)
        fragmentShader: "steam.frag.qsb"
        NumberAnimation on progress { from: 0; to: 1; duration: 800 }
        Behavior on opacity {
            NumberAnimation { duration: 240; easing.type: Easing.InCubic }
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.lockscreenVeilTop }
            GradientStop { position: 0.34; color: Theme.lockscreenVeilDate }
            GradientStop { position: 0.50; color: Theme.lockscreenVeilCenter }
            GradientStop { position: 0.70; color: "transparent" }
            GradientStop { position: 1.0; color: Theme.lockscreenVeilBottom }
        }
    }

    ClockVeil {
        id: veil
        picture: wallpaper.source
        night: root.night
        unit: root.unit
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height * 0.32 - height / 2
        visible: !root.exiting
    }

    MouseArea {
        anchors.fill: parent
        onPressed: {
            root.closeMenus()
            powerRow.cancelPending()
            entryKey.forceActiveFocus()
        }
    }

    Item {
        id: content
        anchors.fill: parent
        opacity: root.exiting ? 0 : 1
        scale: root.exiting ? 1.02 : 1
        Behavior on opacity {
            NumberAnimation { duration: 240; easing.type: Easing.InCubic }
        }
        Behavior on scale {
            NumberAnimation { duration: 260; easing.type: Easing.InCubic }
        }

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
                text: Qt.formatTime(root.nowTime, root.twelveHours ? "h:mm AP" : "HH:mm").split(" ")[0]
                color: root.ink
                font.family: root.fontUI
                font.pixelSize: Math.round(132 * root.unit)
                font.weight: Font.Light
                font.letterSpacing: -2.5 * root.unit
                font.features: ({ "tnum": 1 })
            }
            Text {
                x: (parent.width - width) / 2
                text: {
                    var t = root.nowTime.toLocaleDateString(Qt.locale(root.txt("en_GB", "es_ES")),
                        root.txt("dddd, d MMMM", "dddd, d 'de' MMMM"))
                    return t.length > 0 ? t.charAt(0).toUpperCase() + t.slice(1) : ""
                }
                color: Theme.mix(Theme.lockscreenDate, root.ink, veil.need)
                font.family: root.fontUI
                font.pixelSize: Math.round(21 * root.unit)
                font.weight: Font.Normal
            }
        }

        Column {
            id: userBlock
            x: (parent.width - width) / 2
            y: Math.round(root.height * 0.42 + (1 - root.entry) * 16)
            spacing: 10 * root.unit
            opacity: root.entry

            Item {
                id: avatarBox
                x: (parent.width - width) / 2
                width: Math.round(64 * root.unit)
                height: width

                Rectangle {
                    anchors.fill: parent
                    anchors.margins: -5
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.aeroBlue
                    opacity: root.keyName.length > 0 || root.checking ? 0.45 : 0
                    Behavior on opacity {
                        NumberAnimation { duration: 280 }
                    }
                }

                DefaultAvatar {
                    anchors.fill: parent
                    visible: !mainAvatar.items && !spareAvatar.items
                }

                Item {
                    id: maskAvatar
                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "black"
                    }
                }

                Image {
                    id: mainAvatar
                    anchors.fill: parent
                    source: String(root.userIcon).indexOf("/sddm/faces/") >= 0 ? "" : root.fileUrl(root.userIcon)
                    sourceSize.width: Math.max(1, width * 2)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    mipmap: true
                    visible: false
                    readonly property bool items: source.toString() !== "" && status === Image.Ready
                }

                Image {
                    id: spareAvatar
                    anchors.fill: parent
                    source: mainAvatar.items ? "" : root.fileUrl(root.fallbackAvatar)
                    sourceSize.width: Math.max(1, width * 2)
                    fillMode: Image.PreserveAspectCrop
                    smooth: true
                    mipmap: true
                    visible: false
                    readonly property bool items: source.toString() !== "" && status === Image.Ready
                }

                MultiEffect {
                    anchors.fill: parent
                    source: mainAvatar.items ? mainAvatar : spareAvatar
                    visible: mainAvatar.items || spareAvatar.items
                    maskEnabled: true
                    maskSource: maskAvatar
                }

                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.glassBorder
                }
            }

            Item {
                id: nameRow
                x: (parent.width - width) / 2
                width: Math.max(nameLabelText.implicitWidth, userButton.visible ? userButton.width : 0)
                height: Math.round(28 * root.unit)

                Text {
                    id: nameLabelText
                    anchors.centerIn: parent
                    visible: !root.hasSeveralUsers
                    text: root.userName
                    textFormat: Text.PlainText
                    color: Theme.lockscreenName
                    font.family: root.fontUI
                    font.pixelSize: Math.round(17 * root.unit)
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
                    id: userButton
                    anchors.centerIn: parent
                    visible: root.hasSeveralUsers
                    width: userButtonContent.implicitWidth + 22 * root.unit
                    height: Math.round(28 * root.unit)
                    activeFocusOnTab: visible
                    property int featured: root.validUserIndex
                    readonly property bool hasGlass: userArea.containsMouse || root.userMenuOpen || activeFocus
                    Accessible.role: Accessible.ComboBox
                    Accessible.name: root.txt("User: ", "Usuario: ") + root.userName
                    Accessible.onPressAction: toggleUserMenu()

                    function toggleUserMenu() {
                        root.sessionMenuOpen = false
                        powerRow.cancelPending()
                        if (!root.userMenuOpen) {
                            featured = root.validUserIndex
                            root.userMenuOpen = true
                        } else {
                            root.userMenuOpen = false
                        }
                    }

                    onActiveFocusChanged: {
                        if (!activeFocus && root.userMenuOpen)
                            root.userMenuOpen = false
                    }

                    Glass {
                        anchors.fill: parent
                        visible: userArea.containsMouse || root.userMenuOpen || userButton.activeFocus
                        cornerRadius: height / 2
                        revive: false
                        hasShadow: false
                        alpha: Theme.menuOpacity
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: userButton.activeFocus
                        radius: height / 2
                        color: "transparent"
                        border.width: Theme.focusWidth
                        border.color: Theme.focusRing
                    }

                    Row {
                        id: userButtonContent
                        anchors.centerIn: parent
                        spacing: 6 * root.unit
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.userName
                            textFormat: Text.PlainText
                            color: userButton.hasGlass ? Theme.text : Theme.lockscreenName
                            font.family: root.fontUI
                            font.pixelSize: Math.round(17 * root.unit)
                            font.weight: Font.DemiBold
                        }
                        Shape {
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(10 * root.unit)
                            height: width
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                scale: Qt.size(root.unit, root.unit)
                                strokeColor: userButton.hasGlass ? Theme.text : root.ink
                                strokeWidth: 1.6
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: root.userMenuOpen ? "M2 6.8 L5 3.5 L8 6.8" : "M2 3.5 L5 6.8 L8 3.5" }
                            }
                        }
                    }

                    MouseArea {
                        id: userArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            userButton.forceActiveFocus()
                            userButton.toggleUserMenu()
                        }
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            if (root.userMenuOpen)
                                root.pickUser(userButton.featured)
                            else
                                userButton.toggleUserMenu()
                            event.accepted = true
                        } else if (event.key === Qt.Key_Up) {
                            if (root.userCount > 0) {
                                if (root.userMenuOpen)
                                    userButton.featured = (userButton.featured - 1 + root.userCount) % root.userCount
                                else
                                    {
                                    root.pickUser((root.validUserIndex - 1 + root.userCount) % root.userCount)
                                    userButton.forceActiveFocus()
                                }
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Down) {
                            if (root.userCount > 0) {
                                if (root.userMenuOpen)
                                    userButton.featured = (userButton.featured + 1) % root.userCount
                                else
                                    {
                                    root.pickUser((root.validUserIndex + 1) % root.userCount)
                                    userButton.forceActiveFocus()
                                }
                            }
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.cancelDismiss()
                            event.accepted = true
                        }
                    }
                }
            }

            Item {
                width: 1
                height: 2 * root.unit
            }

            Item {
                id: field
                x: (parent.width - width) / 2
                width: Math.round(280 * root.unit)
                height: Math.round(38 * root.unit)
                readonly property int maxDots: 13
                property real jolt: 0
                property real pulse: 0
                property real alertError: 0
                transform: Translate { x: field.jolt }

                readonly property bool isHovered: fieldArea.containsMouse
                readonly property bool pressed: fieldArea.pressed
                readonly property bool hasCursor: entryKey.activeFocus && !root.checking && !root.exiting

                scale: pressed ? 0.985 : 1
                Behavior on scale {
                    NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 1.4 }
                }

                function playSound() {
                    cursorKey.flare()
                    pulseAnimation.restart()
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
                    readOnly: root.checking || root.exiting
                    inputMethodHints: Qt.ImhSensitiveData | Qt.ImhHiddenText | Qt.ImhNoPredictiveText
                    focus: true
                    activeFocusOnTab: true
                    Accessible.role: Accessible.EditableText
                    Accessible.name: root.txt("Password for ", "Contraseña de ") + root.userName
                    Accessible.passwordEdit: true
                    Accessible.focusable: true
                    Accessible.description: root.checking ? root.txt("Checking…", "Comprobando…")
                        : (root.noticeInfo !== "" ? root.noticeInfo : (root.noticeError !== "" ? root.noticeError : ""))
                    onTextChanged: {
                        if (text !== root.keyName) {
                            root.keyName = text
                            if (text.length > 0) {
                                if (root.noticeError !== "")
                                    root.noticeError = ""
                                if (root.noticeInfo !== "")
                                    root.noticeInfo = ""
                            }
                            cursorKey.flare()
                            pulseAnimation.restart()
                        }
                    }
                    Keys.onReturnPressed: root.dispatch()
                    Keys.onEnterPressed: root.dispatch()
                    Keys.onEscapePressed: root.cancelDismiss()
                }

                MouseArea {
                    id: fieldArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.IBeamCursor
                    onPressed: {
                        root.closeMenus()
                        powerRow.cancelPending()
                        entryKey.forceActiveFocus()
                        field.playSound()
                    }
                }

                Item {
                    anchors.fill: parent

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: field.pressed ? Theme.accentSoft : (field.isHovered ? Theme.hoverSoft : "transparent")
                        Behavior on color { ColorAnimation { duration: Theme.durTone } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.indicator
                        opacity: Math.min(1, field.pulse
                            + (field.pressed ? 0.85 : 0)
                            + (entryKey.activeFocus ? 1
                                : (field.isHovered ? 0.4 : 0)))
                        Behavior on opacity { NumberAnimation { duration: Theme.durMedium } }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: height / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Theme.coral
                        opacity: field.alertError
                    }

                    Item {
                        id: keyLabelArea
                        anchors.left: parent.left
                        anchors.leftMargin: Math.round(12 * root.unit)
                        anchors.right: sendButton.left
                        anchors.rightMargin: Math.round(8 * root.unit)
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        clip: true

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: Math.round(6 * root.unit)
                            anchors.verticalCenter: parent.verticalCenter
                            visible: root.keyName.length === 0
                            text: root.exiting ? root.txt("Welcome", "Bienvenido")
                                : (root.checking ? root.txt("Checking…", "Comprobando…") : root.txt("Password", "Contraseña"))
                            color: Theme.dimmed
                            font.family: root.fontUI
                            font.pixelSize: Math.max(12, Math.round(15 * root.unit))
                        }

                        Row {
                            id: dotRow
                            anchors.left: parent.left
                            anchors.leftMargin: Math.round(6 * root.unit)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Math.round(6 * root.unit)
                            Repeater {
                                model: Math.min(root.keyName.length, field.maxDots)
                                delegate: Rectangle {
                                    id: dot
                                    width: Math.round(8 * root.unit)
                                    height: width
                                    radius: width / 2
                                    color: Theme.text
                                    opacity: root.checking ? 0.4 : 0.96
                                    property real fall: 1
                                    transform: Translate { y: -7 * dot.fall }
                                    scale: 1 - 0.6 * dot.fall
                                    Component.onCompleted: fallAnimation.start()
                                    NumberAnimation {
                                        id: fallAnimation
                                        target: dot
                                        property: "fall"
                                        to: 0
                                        duration: 200
                                        easing.type: Easing.OutBack
                                        easing.overshoot: 2.2
                                    }
                                }
                            }
                            Text {
                                visible: root.keyName.length > field.maxDots
                                anchors.verticalCenter: parent.verticalCenter
                                text: "+"
                                color: Theme.text
                                opacity: root.checking ? 0.4 : 0.82
                                font.family: root.fontUI
                                font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                                font.weight: Font.DemiBold
                            }
                        }

                        Rectangle {
                            id: cursorKey
                            readonly property bool hasDots: root.keyName.length > 0
                            x: hasDots ? Math.min(dotRow.x + dotRow.width + Math.round(5 * root.unit), keyLabelArea.width - width) : 0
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
                                if (field.hasCursor)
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
                    }

                    Rectangle {
                        id: sendButton
                        anchors.right: parent.right
                        anchors.rightMargin: Math.round(5 * root.unit)
                        anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(24, Math.round(28 * root.unit))
                        height: width
                        radius: width / 2
                        readonly property bool seen: root.keyName.length > 0 || root.checking
                        Accessible.role: Accessible.Button
                        Accessible.name: root.txt("Sign in", "Iniciar sesión")
                        Accessible.onPressAction: root.dispatch()
                        opacity: seen ? 1 : 0
                        scale: (seen ? 1 : 0.6) * (sendArea.pressed ? 0.92 : 1)
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                        color: "transparent"
                        Relief {
                            anchors.fill: parent
                            radius: parent.radius
                            isOn: true
                            isHovered: sendArea.containsMouse
                            sunken: sendArea.pressed
                        }

                        Shape {
                            id: sendArrow
                            anchors.centerIn: parent
                            visible: !root.checking
                            width: Math.round(14 * root.unit)
                            height: width
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                scale: Qt.size(sendArrow.width / 16, sendArrow.height / 16)
                                strokeColor: Theme.textOnAccent
                                strokeWidth: 2.1
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M3 8 L13 8 M8.5 3.5 L13 8 L8.5 12.5" }
                            }
                        }

                        Rectangle {
                            id: spin
                            anchors.centerIn: parent
                            visible: root.checking
                            width: Math.round(parent.width * 0.52)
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
                            RotationAnimator on rotation {
                                running: spin.visible
                                from: 0
                                to: 360
                                duration: 800
                                loops: Animation.Infinite
                            }
                        }
                        MouseArea {
                            id: sendArea
                            anchors.fill: parent
                            enabled: sendButton.seen && !root.checking
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.dispatch()
                        }
                    }
                }
            }

            Item {
                id: noticeGap
                x: (parent.width - width) / 2
                width: Math.max(1, noticeChip.width)
                height: Math.round(28 * root.unit)
                readonly property bool hasInfo: root.noticeInfo !== ""
                readonly property bool hasError: root.noticeError !== ""
                readonly property bool hasCaps: !hasInfo && !hasError && root.lockCaps
                readonly property string text: hasInfo ? root.noticeInfo
                    : (hasError ? root.noticeError
                    : (hasCaps ? root.txt("Caps Lock is on", "Bloq Mayús activado") : ""))

                Rectangle {
                    id: noticeChip
                    anchors.centerIn: parent
                    width: noticeRow.implicitWidth + 24 * root.unit
                    height: Math.round(26 * root.unit)
                    radius: height / 2
                    color: "transparent"
                    Glass {
                        anchors.fill: parent
                        cornerRadius: height / 2
                        elevation: 1
                        revive: false
                        hasShadow: false
                        alpha: Theme.menuOpacity
                    }
                    opacity: noticeGap.text !== "" ? 1 : 0
                    visible: opacity > 0.01
                    Accessible.role: Accessible.AlertMessage
                    Accessible.name: noticeGap.text
                    Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

                    Row {
                        id: noticeRow
                        anchors.centerIn: parent
                        spacing: 7 * root.unit
                        Rectangle {
                            visible: noticeGap.hasError || noticeGap.hasInfo
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(7 * root.unit)
                            height: width
                            radius: width / 2
                            color: noticeGap.hasError ? Theme.coral : Theme.indicator
                        }
                        Shape {
                            visible: noticeGap.hasCaps
                            anchors.verticalCenter: parent.verticalCenter
                            width: Math.round(12 * root.unit)
                            height: width
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                scale: Qt.size(root.unit, root.unit)
                                strokeColor: Theme.amberText
                                strokeWidth: 1.8
                                fillColor: "transparent"
                                capStyle: ShapePath.RoundCap
                                joinStyle: ShapePath.RoundJoin
                                PathSvg { path: "M6 1.5 L10.5 6.5 L8 6.5 L8 9 L4 9 L4 6.5 L1.5 6.5 Z M4 11.2 L8 11.2" }
                            }
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: noticeGap.text
                            textFormat: Text.PlainText
                            color: Theme.text
                            font.family: root.fontUI
                            font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }

        Glass {
            id: popupUsers
            visible: root.hasSeveralUsers && root.userMenuOpen
            x: (parent.width - width) / 2
            y: userBlock.y + avatarBox.height + nameRow.height + 24 * root.unit
            width: Math.round(220 * root.unit)
            height: listUsers.implicitHeight + 12 * root.unit
            cornerRadius: Theme.menuRadius
            elevation: 3
            revive: false
            alpha: 0.92
            z: 20

            Column {
                id: listUsers
                anchors.fill: parent
                anchors.margins: 6 * root.unit
                spacing: 2

                Repeater {
                    model: (typeof userModel !== "undefined") ? userModel : null
                    delegate: Rectangle {
                        id: userRow
                        required property int index
                        required property string name
                        required property string realName
                        readonly property bool selected: index === root.validUserIndex
                        readonly property bool focusedKeyboard: userButton.activeFocus && index === userButton.featured
                        width: listUsers.width
                        height: Math.round(32 * root.unit)
                        radius: height / 2
                        color: selected ? Theme.accentSoft
                            : ((userHit.containsMouse || focusedKeyboard) ? Theme.hoverSoft : "transparent")
                        border.width: focusedKeyboard ? 1.5 : 0
                        border.color: focusedKeyboard ? Theme.focusRing : "transparent"
                        Accessible.role: Accessible.ListItem
                        Accessible.name: realName !== "" ? realName : name

                        Text {
                            anchors.left: parent.left
                            anchors.leftMargin: 12 * root.unit
                            anchors.right: parent.right
                            anchors.rightMargin: 12 * root.unit
                            anchors.verticalCenter: parent.verticalCenter
                            text: userRow.realName !== "" ? userRow.realName : userRow.name
                            textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: Theme.text
                            font.family: root.fontUI
                            font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                            font.weight: userRow.selected ? Font.DemiBold : Font.Normal
                        }

                        MouseArea {
                            id: userHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: userButton.featured = userRow.index
                            onClicked: root.pickUser(userRow.index)
                        }
                    }
                }
            }
        }

        Item {
            id: sessionSelector
            visible: root.sessionCount > 0
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: Math.round(28 * root.unit)
            anchors.bottomMargin: Math.round(26 * root.unit)
            width: sessionButtonRow.implicitWidth + 24 * root.unit
            height: Math.round(34 * root.unit)
            opacity: root.entry
            activeFocusOnTab: visible
            Accessible.role: Accessible.ComboBox
            Accessible.name: root.txt("Session: ", "Sesión: ") + root.sessionName
            Accessible.onPressAction: toggleSessionMenu()

            function toggleSessionMenu() {
                root.userMenuOpen = false
                powerRow.cancelPending()
                root.sessionMenuOpen = !root.sessionMenuOpen
            }

            onActiveFocusChanged: {
                if (!activeFocus && root.sessionMenuOpen)
                    root.sessionMenuOpen = false
            }

            Glass {
                anchors.fill: parent
                cornerRadius: height / 2
                elevation: 3
                revive: false
                shadowScale: 0.5
                alpha: Theme.menuOpacity
            }
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: (sessionArea.pressed || root.sessionMenuOpen) ? Theme.accentSoft
                    : (sessionArea.containsMouse ? Theme.hoverSoft : "transparent")
                border.width: sessionSelector.activeFocus ? Theme.focusWidth : 0
                border.color: Theme.focusRing
                Behavior on color { ColorAnimation { duration: Theme.durTone } }
            }

            Row {
                id: sessionButtonRow
                anchors.centerIn: parent
                spacing: 8 * root.unit

                Shape {
                    id: desktopIcon
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(14 * root.unit)
                    height: width
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        scale: Qt.size(desktopIcon.width / 16, desktopIcon.height / 16)
                        strokeColor: Theme.text
                        strokeWidth: 1.45
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: "M2.5 3.5 L13.5 3.5 A1 1 0 0 1 14.5 4.5 L14.5 10.5 A1 1 0 0 1 13.5 11.5 L2.5 11.5 A1 1 0 0 1 1.5 10.5 L1.5 4.5 A1 1 0 0 1 2.5 3.5 Z M5.5 13.5 L10.5 13.5" }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.sessionName
                    textFormat: Text.PlainText
                    color: Theme.text
                    font.family: root.fontUI
                    font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                    font.weight: Font.DemiBold
                }

                Shape {
                    id: sessionChevron
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(10 * root.unit)
                    height: width
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        scale: Qt.size(sessionChevron.width / 10, sessionChevron.height / 10)
                        strokeColor: Theme.text
                        strokeWidth: 1.5
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin
                        PathSvg { path: root.sessionMenuOpen ? "M2 6.5 L5 3.5 L8 6.5" : "M2 3.5 L5 6.5 L8 3.5" }
                    }
                }
            }

            MouseArea {
                id: sessionArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    sessionSelector.forceActiveFocus()
                    sessionSelector.toggleSessionMenu()
                }
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                    if (root.sessionMenuOpen) {
                        root.sessionMenuOpen = false
                        entryKey.forceActiveFocus()
                    } else {
                        sessionSelector.toggleSessionMenu()
                    }
                    event.accepted = true
                } else if (event.key === Qt.Key_Up) {
                    if (root.sessionCount > 0)
                        root.sessionIndex = (root.validSessionIndex - 1 + root.sessionCount) % root.sessionCount
                    event.accepted = true
                } else if (event.key === Qt.Key_Down) {
                    if (root.sessionCount > 0)
                        root.sessionIndex = (root.validSessionIndex + 1) % root.sessionCount
                    event.accepted = true
                } else if (event.key === Qt.Key_Escape) {
                    root.cancelDismiss()
                    event.accepted = true
                }
            }
        }

        Glass {
            id: popupSessions
            visible: root.sessionMenuOpen && root.sessionCount > 0
            anchors.left: sessionSelector.left
            anchors.bottom: sessionSelector.top
            anchors.bottomMargin: Math.round(8 * root.unit)
            width: Math.max(sessionSelector.width, Math.round(216 * root.unit))
            height: listSessions.implicitHeight + 12 * root.unit
            cornerRadius: Theme.menuRadius
            elevation: 3
            revive: false
            alpha: 0.92
            z: 20

            Column {
                id: listSessions
                anchors.fill: parent
                anchors.margins: 6 * root.unit
                spacing: 2

                Repeater {
                    model: (typeof sessionModel !== "undefined") ? sessionModel : null
                    delegate: Rectangle {
                        id: sessionRow
                        required property int index
                        required property string name
                        readonly property bool chosen: index === root.validSessionIndex
                        width: listSessions.width
                        height: Math.round(32 * root.unit)
                        radius: height / 2
                        color: chosen ? Theme.accentSoft : (sessionHit.containsMouse ? Theme.hoverSoft : "transparent")
                        border.width: (sessionSelector.activeFocus && chosen) ? 1.5 : 0
                        border.color: (sessionSelector.activeFocus && chosen) ? Theme.focusRing : "transparent"
                        Accessible.role: Accessible.ListItem
                        Accessible.name: name

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 10 * root.unit
                            anchors.rightMargin: 10 * root.unit
                            spacing: 8 * root.unit

                            Text {
                                width: parent.width - 18 * root.unit
                                anchors.verticalCenter: parent.verticalCenter
                                text: sessionRow.name
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.text
                                font.family: root.fontUI
                                font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                                font.weight: sessionRow.chosen ? Font.DemiBold : Font.Normal
                            }

                            Shape {
                                id: sessionCheck
                                anchors.verticalCenter: parent.verticalCenter
                                visible: sessionRow.chosen
                                width: Math.round(12 * root.unit)
                                height: width
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    scale: Qt.size(sessionCheck.width / 12, sessionCheck.height / 12)
                                    strokeColor: Theme.link
                                    strokeWidth: 1.8
                                    fillColor: "transparent"
                                    capStyle: ShapePath.RoundCap
                                    joinStyle: ShapePath.RoundJoin
                                    PathSvg { path: "M2 6.2 L4.8 9 L10 3.2" }
                                }
                            }
                        }

                        MouseArea {
                            id: sessionHit
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.sessionIndex = sessionRow.index
                                root.sessionMenuOpen = false
                                entryKey.forceActiveFocus()
                            }
                        }
                    }
                }
            }
        }

        Row {
            id: powerRow
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: Math.round(28 * root.unit)
            anchors.bottomMargin: Math.round(26 * root.unit)
            spacing: Math.round(6 * root.unit)
            opacity: root.entry

            property string pending: ""
            property real pendingFrom: 0
            property string hoveredKind: ""

            Timer {
                id: pendingExpiry
                interval: 4000
                onTriggered: powerRow.pending = ""
            }

            function cancelPending() {
                if (pending !== "") {
                    pending = ""
                    pendingExpiry.stop()
                }
            }

            function enableAction(kindName) {
                root.closeMenus()

                if (kindName === "suspend") {
                    cancelPending()
                    if (typeof sddm !== "undefined" && sddm)
                        sddm.suspend()
                    return
                }
                if (pending !== kindName) {
                    pending = kindName
                    pendingFrom = Date.now()
                    pendingExpiry.restart()
                    return
                }
                if (Date.now() - pendingFrom < 400)
                    return
                pending = ""
                pendingExpiry.stop()
                if (typeof sddm === "undefined" || !sddm)
                    return
                if (kindName === "restart")
                    sddm.reboot()
                else if (kindName === "shutdown")
                    sddm.powerOff()
            }

            Rectangle {
                id: powerLabelBox
                anchors.verticalCenter: parent.verticalCenter
                readonly property var names: ({
                    suspend: root.txt("Sleep", "Suspender"),
                    restart: root.txt("Restart", "Reiniciar"),
                    shutdown: root.txt("Shut down", "Apagar")
                })
                readonly property bool confirming: powerRow.pending !== ""
                readonly property string text: powerRow.pending === "restart" ? root.txt("Restart? Press again", "¿Reiniciar? Pulsa otra vez")
                    : (powerRow.pending === "shutdown" ? root.txt("Shut down? Press again", "¿Apagar? Pulsa otra vez")
                    : (names[powerRow.hoveredKind] || ""))
                width: text !== "" ? (powerLabelText.implicitWidth + Math.round((confirming ? 20 : 10) * root.unit)) : 0
                height: Math.round(28 * root.unit)
                radius: height / 2
                color: "transparent"
                Glass {
                    anchors.fill: parent
                    visible: powerLabelBox.confirming
                    cornerRadius: height / 2
                    elevation: 1
                    revive: false
                    hasShadow: false
                    alpha: Theme.menuOpacity
                }
                Rectangle {
                    anchors.fill: parent
                    visible: powerLabelBox.confirming
                    radius: height / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Theme.coral
                }
                opacity: text !== "" ? 0.98 : 0
                visible: opacity > 0.01
                clip: true
                Accessible.role: confirming ? Accessible.AlertMessage : Accessible.StaticText
                Accessible.name: text
                Behavior on opacity { NumberAnimation { duration: 150 } }

                Text {
                    id: powerLabelText
                    anchors.centerIn: parent
                    text: powerLabelBox.text
                    textFormat: Text.PlainText
                    color: powerLabelBox.confirming ? Theme.coralText : root.ink
                    font.family: root.fontUI
                    font.pixelSize: Math.max(12, Math.round(13 * root.unit))
                    font.weight: Font.DemiBold
                    layer.enabled: !powerLabelBox.confirming
                    layer.effect: MultiEffect {
                        shadowEnabled: true
                        shadowColor: root.shadowText
                        shadowBlur: 0.5
                    }
                }
            }

            Repeater {
                model: [
                    { kindName: "suspend", available: root.allowSuspend },
                    { kindName: "restart", available: root.canRestart },
                    { kindName: "shutdown", available: root.canPoweroff }
                ]
                delegate: Item {
                    id: option
                    required property var modelData
                    readonly property bool asking: powerRow.pending === modelData.kindName
                    visible: Boolean(modelData.available)
                    width: visible ? Math.round(36 * root.unit) : 0
                    height: Math.round(36 * root.unit)
                    activeFocusOnTab: visible
                    Accessible.role: Accessible.Button
                    Accessible.name: powerLabelBox.names[modelData.kindName] || ""
                    Accessible.description: asking ? powerLabelBox.text
                        : (modelData.kindName === "suspend" ? "" : root.txt("Press twice to confirm", "Pide una segunda pulsación para confirmar"))
                    Accessible.onPressAction: powerRow.enableAction(modelData.kindName)

                    onActiveFocusChanged: {
                        if (activeFocus)
                            powerRow.hoveredKind = modelData.kindName
                        else if (powerRow.hoveredKind === modelData.kindName && !powerArea.containsMouse)
                            powerRow.hoveredKind = ""
                    }

                    Item {
                        id: halo
                        anchors.fill: parent
                        readonly property bool seen: powerArea.containsMouse || option.asking || option.activeFocus
                        visible: opacity > 0.01
                        opacity: seen ? 1 : 0
                        scale: powerArea.pressed ? 0.92 : 1
                        Behavior on opacity { NumberAnimation { duration: Theme.durTone } }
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
                            visible: option.asking || option.activeFocus
                            color: option.asking ? Qt.alpha(Theme.coral, 0.18) : "transparent"
                            border.width: option.activeFocus ? Theme.focusWidth : 1
                            border.color: option.activeFocus ? Theme.focusRing : Theme.coral
                        }
                    }

                    IcoSession {
                        anchors.centerIn: parent
                        width: Math.round(19 * root.unit)
                        height: width
                        kindName: option.modelData.kindName
                        color: option.asking ? Theme.coralText : (halo.seen ? Theme.text : root.ink)
                        opacity: halo.seen ? 1 : 0.80
                        layer.enabled: !halo.seen
                        layer.effect: MultiEffect {
                            shadowEnabled: true
                            shadowColor: root.shadowText
                            shadowBlur: 0.5
                        }
                    }

                    MouseArea {
                        id: powerArea
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onContainsMouseChanged: {
                            if (containsMouse)
                                powerRow.hoveredKind = option.modelData.kindName
                            else if (powerRow.hoveredKind === option.modelData.kindName && !option.activeFocus)
                                powerRow.hoveredKind = ""
                        }
                        onClicked: powerRow.enableAction(option.modelData.kindName)
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                            if (!event.isAutoRepeat)
                                powerRow.enableAction(option.modelData.kindName)
                            event.accepted = true
                        } else if (event.key === Qt.Key_Escape) {
                            root.cancelDismiss()
                            event.accepted = true
                        }
                    }
                }
            }
        }
    }
}
