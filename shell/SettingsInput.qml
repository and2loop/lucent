// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    idx: 3
    heading: I18n.t("settings.input")

    property var values: ({ layout: "us", touchpad_natural: true, touchpad_tap: true, touchpad_dwt: true,
                           touchpad_speed: 0, mouse_natural: false, mouse_speed: 0, mouse_flat: true })
    readonly property var layouts: ["us", "es", "latam", "gb", "fr", "de", "pt", "it"]
    property bool custom: false

    Process {
        id: query
        command: [Paths.lucentConfig, "input", "get"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                try {
                    view.values = JSON.parse(text)
                } catch (e) {
                }
            }
        }
    }
    Component.onCompleted: query.running = true
    Connections {
        target: Backend
        function onDone(group, ok) {
            if (group === "input")
                query.running = true
        }
    }
    function write(key, value) {
        var next = Object.assign({}, values)
        next[key] = value
        values = next
        Backend.run(["input", "set", key, String(value)])
    }
    function layoutChoices() {
        var list = layouts.map(c => ({ value: c, text: I18n.t("layout." + c) + " (" + c + ")" }))
        if (layouts.indexOf(values.layout) < 0)
            list.push({ value: values.layout, text: values.layout })
        list.push({ value: "", text: I18n.t("layout.custom") })
        return list
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.layout")
            detailText: Backend.lastErrorGroup === "input" ? Backend.lastError : ""
            keywords: ["settings.input", "settings.keyboard", "settings.layout"]
            synonyms: "keyboard layout teclado distribución idioma"
            SettingsChoice {
                label: I18n.t("settings.layout")
                options: view.layoutChoices()
                val: view.custom ? "" : view.values.layout
                onPick: v => {
                    view.custom = v === ""
                    if (v !== "")
                        view.write("layout", v)
                }
            }
        }
        SettingsRow {
            available: view.custom
            heading: I18n.t("settings.layout_code")
            keywords: ["settings.input", "settings.layout_code"]
            Rectangle {
                width: Theme.letter(160)
                height: Math.max(30, Theme.letter(30))
                radius: height / 2
                color: Theme.tooltip
                border.width: 1
                border.color: code.activeFocus ? Theme.indicator : Theme.controlBorder
                TextInput {
                    id: code
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    clip: true
                    activeFocusOnTab: true
                    color: Theme.text
                    selectionColor: Theme.aeroBlue
                    selectedTextColor: Theme.textOnAccent
                    font.family: Paths.fontMono
                    font.pixelSize: Theme.bodySize
                    Accessible.name: I18n.t("settings.layout_code")
                    validator: RegularExpressionValidator { regularExpression: /[a-z]{2,8}(,[a-z]{2,8}){0,3}/ }
                    onAccepted: {
                        view.write("layout", text)
                        view.custom = false
                        clear()
                    }
                }
            }
        }
    }

    Repeater {
        model: ["touchpad", "mouse"]
        SettingsGroup {
            id: device
            required property string modelData
            readonly property bool pad: modelData === "touchpad"

            SettingsRow {
                heading: I18n.t(device.pad ? "settings.touchpad_natural" : "settings.mouse_natural")
                keywords: ["settings.input", "settings." + device.modelData, "settings.touchpad_natural", "settings.mouse_natural"]
                synonyms: "natural scroll desplazamiento"
                Switch {
                    label: I18n.t(device.pad ? "settings.touchpad_natural" : "settings.mouse_natural")
                    isActive: view.values[device.modelData + "_natural"]
                    onChange: v => view.write(device.modelData + "_natural", v)
                }
            }
            SettingsRow {
                available: device.pad
                heading: I18n.t("settings.tap")
                keywords: ["settings.input", "settings.touchpad", "settings.tap"]
                synonyms: "tap click tocar pulsar"
                Switch {
                    label: I18n.t("settings.tap")
                    isActive: view.values.touchpad_tap
                    onChange: v => view.write("touchpad_tap", v)
                }
            }
            SettingsRow {
                available: device.pad
                heading: I18n.t("settings.dwt")
                keywords: ["settings.input", "settings.touchpad", "settings.dwt"]
                synonyms: "palm typing escribir palma"
                Switch {
                    label: I18n.t("settings.dwt")
                    isActive: view.values.touchpad_dwt
                    onChange: v => view.write("touchpad_dwt", v)
                }
            }
            SettingsRow {
                heading: I18n.t(device.pad ? "settings.touchpad_speed" : "settings.mouse_speed")
                detailText: I18n.t("settings.slow_fast")
                keywords: ["settings.input", "settings." + device.modelData, "settings.touchpad_speed", "settings.mouse_speed"]
                synonyms: "pointer speed sensitivity velocidad puntero sensibilidad"
                Slider {
                    width: Theme.letter(220)
                    compact: true
                    label: I18n.t(device.pad ? "settings.touchpad_speed" : "settings.mouse_speed")
                    val: (view.values[device.modelData + "_speed"] + 1) * 50
                    onRelease: v => view.write(device.modelData + "_speed", Math.round(v / 5 - 10) / 10)
                }
            }
            SettingsRow {
                available: !device.pad
                heading: I18n.t("settings.acceleration")
                keywords: ["settings.input", "settings.mouse", "settings.acceleration"]
                synonyms: "acceleration flat adaptive aceleración"
                Switch {
                    label: I18n.t("settings.acceleration")
                    isActive: !view.values.mouse_flat
                    onChange: v => view.write("mouse_flat", !v)
                }
            }
        }
    }
}
