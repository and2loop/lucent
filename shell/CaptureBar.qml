// SPDX-License-Identifier: GPL-3.0-or-later

pragma ComponentBehavior: Bound
import QtQuick

Popup {
    id: win

    keyName: "captureBar"
    fastKeyboard: true
    spaceNames: "quickshell-bar-capture"
    blurRadius: Theme.menuRadius
    blurTarget: glass
    curveLinear: Theme.curveExit

    // Keys follow the language, and no two actions share one.
    readonly property var keys: I18n.language === "es"
        ? { region: "Z", window: "V", screen: "P", ocr: "T", record: "G", stop: "X" }
        : { region: "A", window: "W", screen: "S", ocr: "C", record: "R", stop: "X" }
    function labelled(label, letter) {
        var i = label.toUpperCase().indexOf(letter)
        return i < 0 ? label + " (<u>" + letter + "</u>)"
            : label.slice(0, i) + "<u>" + label.charAt(i) + "</u>" + label.slice(i + 1)
    }

    readonly property var buttons: [
        { actionName: "region", kindName: "zone", label: I18n.t("cap.zone") },
        { actionName: "window", kindName: "window", label: I18n.t("cap.window") },
        { actionName: "screen", kindName: "screen", label: I18n.t("cap.screen") },
        { actionName: "ocr", kindName: "text", label: I18n.t("cap.copy_text") },
        ShellState.isRecording
            ? { actionName: "stop", kindName: "stop", label: I18n.t("cap.stop") }
            : { actionName: "record", kindName: "record", label: I18n.t("cap.record") }
    ]
    property int marked: 0
    property bool byKeyboard: false

    property real fade: 0
    Behavior on fade {
        NumberAnimation { duration: Theme.durTone }
    }

    function move(step) {
        marked = (marked + step + buttons.length) % buttons.length
    }
    function choose(i) {
        Sounds.playSound("dock_click")
        ShellState.chooseCapture(buttons[i].actionName)
    }
    onAboutToOpen: {
        marked = ShellState.isRecording ? 4 : 0
        fade = 1
        byKeyboard = false
        keyboard.forceActiveFocus()
    }

    Glass {
        alpha: Theme.menuOpacity
        id: glass
        elevation: 3
        cornerRadius: Theme.menuRadius
        width: row.width + 16
        height: row.height + 16
        x: Math.round((win.width - width) / 2)
        y: win.focusRoot.height - height - 112 + (win.motion ? (1 - win.appearance) * Theme.shiftPopup : 0)
        opacity: win.motion ? Math.max(0, Math.min(1, win.appearance)) : win.fade
        transformOrigin: Item.Bottom
        scale: win.motion ? Theme.popupScale + (1 - Theme.popupScale) * Math.max(0, Math.min(1, win.appearance)) : 1
        Accessible.role: Accessible.ToolBar
        Accessible.name: I18n.t("cap.capture")

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: keyboard
            focus: true
            Keys.onPressed: event => {
                if (event.isAutoRepeat && event.key !== Qt.Key_Left && event.key !== Qt.Key_Right) {
                    event.accepted = true
                    return
                }
                win.byKeyboard = true
                if (event.key === Qt.Key_Right || event.key === Qt.Key_Down || (event.key === Qt.Key_Tab && !(event.modifiers & Qt.ShiftModifier)))
                    win.move(1)
                else if (event.key === Qt.Key_Left || event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || event.key === Qt.Key_Tab)
                    win.move(-1)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space)
                    win.choose(win.marked)
                else {
                    var i = win.buttons.findIndex(b => event.key === Qt["Key_" + win.keys[b.actionName]])
                    if (i < 0 || (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)))
                        return
                    win.choose(i)
                }
                event.accepted = true
            }
        }

        Row {
            id: row
            x: 8
            y: 8
            spacing: 4

            Repeater {
                model: win.buttons.length
                Rectangle {
                    id: button
                    required property int index
                    readonly property var item: win.buttons[index]
                    readonly property bool marked: win.marked === index
                    readonly property color ink: marked ? Theme.textOnAccent : Theme.text
                    width: item.actionName === "ocr" ? 104 : 84
                    height: 64
                    radius: 14
                    color: "transparent"
                    scale: area.pressed && win.motion ? 0.97 : 1
                    Behavior on scale {
                        enabled: win.motion
                        NumberAnimation { duration: Theme.durTap; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.curveExit }
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: item.actionName === "stop" ? I18n.t("cap.stop_recording") : item.label
                    Accessible.focusable: true
                    Accessible.focused: marked
                    Accessible.onPressAction: win.choose(index)

                    Relief {
                        anchors.fill: parent
                        radius: button.radius
                        visible: button.marked || area.containsMouse || area.pressed
                        base: button.item.actionName === "stop" ? Theme.coral : Theme.aeroBlue
                        isOn: button.marked
                        isHovered: area.containsMouse
                        sunken: area.pressed
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: 6
                        IcoCapture {
                            anchors.horizontalCenter: parent.horizontalCenter
                            kindName: button.item.kindName
                            color: !button.marked && button.item.actionName === "stop" ? Theme.coral : button.ink
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            color: button.ink
                            font.family: Paths.fontName
                            font.pixelSize: Theme.bodySize
                            font.weight: Font.DemiBold
                            textFormat: Text.StyledText

                            text: win.labelled(button.item.label, win.keys[button.item.actionName])
                        }
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: {
                            win.byKeyboard = false
                            win.marked = button.index
                        }
                        onEntered: Sounds.playSound("hover")
                        onClicked: win.choose(button.index)
                    }
                    FocusRing {
                        display: button.marked && win.byKeyboard
                        cornerRadius: button.radius
                    }
                }
            }
        }
    }
}
