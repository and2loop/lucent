// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell

// Ctrl+Alt+Del: the session actions on the shell's own glass, in the active
// palette and language.
Popup {
    id: win

    keyName: "session"
    fastKeyboard: true
    spaceNames: "quickshell-session"
    blurRadius: Theme.panelRadius
    blurTarget: glass

    readonly property var actions: [
        { kindName: "lock", key: Qt.Key_L, label: I18n.t("session.lock"), order: [Paths.lock], confirm: false, dark: Theme.gemLockDark, live: Theme.gemLockBright },
        { kindName: "quit", key: Qt.Key_E, label: I18n.t("session.log_out"), order: [Paths.niri, "msg", "action", "quit", "--skip-confirmation"], confirm: true, dark: Theme.gemLogOutDark, live: Theme.gemLogOutBright },
        { kindName: "suspend", key: Qt.Key_S, label: I18n.t("session.suspend"), order: [Paths.systemctl, "suspend"], confirm: false, dark: Theme.gemSuspendDark, live: Theme.gemSuspendBright },
        { kindName: "restart", key: Qt.Key_R, label: I18n.t("session.restart"), order: [Paths.systemctl, "reboot"], confirm: true, dark: Theme.gemRestartDark, live: Theme.gemRestartBright },
        { kindName: "shutdown", key: Qt.Key_P, label: I18n.t("session.shut_down"), order: [Paths.systemctl, "poweroff"], confirm: true, dark: Theme.gemPowerOffDark, live: Theme.gemPowerOffBright }
    ]
    readonly property var questions: ({ quit: I18n.t("session.conf_quit"), restart: I18n.t("session.conf_restart"), shutdown: I18n.t("session.conf_poweroff") })
    property int current: 0
    property string pending: ""
    property real pendingFrom: 0

    function press(i) {
        var a = actions[i]
        select(i)
        if (a.confirm && pending !== a.kindName) {
            pending = a.kindName
            pendingFrom = Date.now()
            pendingExpiry.restart()
            Sounds.playSound("toggle")
            return
        }
        // A double press or a held key must not confirm by itself.
        if (a.confirm && Date.now() - pendingFrom < 400)
            return
        cancelPending()
        ShellState.closePopup(win.keyName, true)
        Quickshell.execDetached(a.order)
    }
    function cancelPending() {
        pendingExpiry.stop()
        pending = ""
    }
    function move(step) {
        cancelPending()
        select((current + step + actions.length) % actions.length)
    }
    // The chosen button holds the real keyboard focus, so a screen reader follows it.
    function select(i) {
        current = i
        var item = buttons.itemAt(i)
        if (item)
            item.forceActiveFocus()
    }
    Timer {
        id: pendingExpiry
        interval: 4000
        onTriggered: win.pending = ""
    }
    onAboutToOpen: {
        cancelPending()
        Qt.callLater(select, 0)
    }
    onAboutToClose: cancelPending()

    Glass {
        id: glass
        elevation: 3
        cornerRadius: Theme.panelRadius
        width: content.width + 40
        height: content.height + 32
        anchors.centerIn: parent
        opacity: Math.max(0, Math.min(1, win.appearance))
        scale: 0.96 + 0.04 * win.popupEntrance

        MouseArea {
            anchors.fill: parent
        }
        FocusScope {
            id: keys
            anchors.fill: parent
            focus: true
            Keys.onPressed: event => {
                event.accepted = true
                if (event.isAutoRepeat)
                    return
                if (event.key === Qt.Key_Left || event.key === Qt.Key_Backtab)
                    win.move(-1)
                else if (event.key === Qt.Key_Right || event.key === Qt.Key_Tab)
                    win.move(1)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                    win.press(win.current)
                else {
                    var i = win.actions.findIndex(a => a.key === event.key)
                    if (i >= 0)
                        win.press(i)
                    else
                        event.accepted = false
                }
            }
            Column {
                id: content
                anchors.centerIn: parent
                spacing: 12
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 8
                    Repeater {
                        id: buttons
                        model: win.actions
                        Item {
                            id: button
                            required property var modelData
                            required property int index
                            readonly property bool asking: win.pending === modelData.kindName
                            width: Theme.letter(96)
                            height: gem.height + labelText.height + 14
                            // Tab is handled above; this covers a screen reader moving the focus.
                            onActiveFocusChanged: {
                                if (!activeFocus || win.current === index)
                                    return
                                win.cancelPending()
                                win.current = index
                            }
                            Accessible.role: Accessible.Button
                            Accessible.focusable: true
                            Accessible.name: modelData.label
                            Accessible.description: asking ? win.questions[modelData.kindName] : (modelData.confirm ? I18n.t("session.two_steps") : "")
                            Accessible.onPressAction: win.press(index)
                            GemSession {
                                id: gem
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 6
                                width: 48
                                height: 48
                                iconSize: 24
                                baseDark: button.asking ? Theme.gemPowerOffDark : button.modelData.dark
                                baseBright: button.asking ? Theme.gemPowerOffBright : button.modelData.live
                                kindName: button.modelData.kindName
                                isHovered: zone.containsMouse || win.current === button.index || button.asking
                                sunken: zone.pressed
                            }
                            Label {
                                id: labelText
                                anchors.top: gem.bottom
                                anchors.topMargin: 6
                                width: parent.width
                                horizontalAlignment: Text.AlignHCenter
                                wrapMode: Text.WordWrap
                                elide: Text.ElideNone
                                color: Theme.text
                                font.weight: win.current === button.index ? Font.Bold : Font.DemiBold
                                text: button.modelData.label
                            }
                            FocusRing {
                                display: win.current === button.index
                                cornerRadius: 14
                                slack: 0
                            }
                            MouseArea {
                                id: zone
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: {
                                    if (win.current !== button.index)
                                        win.cancelPending()
                                    win.select(button.index)
                                }
                                onClicked: win.press(button.index)
                            }
                        }
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    kindName: "meta"
                    color: Theme.text
                    opacity: win.pending !== "" ? 1 : 0
                    text: win.questions[win.pending] || " "
                    Accessible.role: Accessible.AlertMessage
                    Accessible.name: win.questions[win.pending] || ""
                    Accessible.ignored: win.pending === ""
                }
            }
        }
    }
}
