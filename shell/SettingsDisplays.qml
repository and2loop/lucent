// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    property string outputName: ""
    idx: 1
    heading: I18n.t("settings.displays")

    property var outputs: []
    Process {
        id: query
        command: [Paths.niri, "msg", "--json", "outputs"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var found = []
                try {
                    var all = JSON.parse(text)
                    for (var name in all)
                        found.push(all[name])
                } catch (e) {
                    return
                }
                found.sort((a, b) => a.name.localeCompare(b.name))
                view.outputs = found
            }
        }
    }
    function refresh() {
        query.running = true
    }
    onVisibleChanged: if (visible) refresh()
    Component.onCompleted: refresh()
    Connections {
        target: Backend
        function onDone(group, ok) {
            if (group === "outputs")
                view.refresh()
        }
    }
    Connections {
        target: Quickshell
        function onScreensChanged() { view.refresh() }
    }

    readonly property var lit: outputs.filter(o => o.current_mode !== null && o.logical)
    function set(name, key, value) {
        Backend.run(["outputs", "set", name, key, String(value)])
    }
    function title(name) {
        return /^(eDP|LVDS|DSI)-/.test(name) ? I18n.t("settings.builtin_display") : name
    }
    function modeValue(m) {
        return m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(3)
    }
    function modeChoices(o) {
        return o.modes.map(m => ({ value: modeValue(m),
            text: m.width + " × " + m.height + " · " + (m.refresh_rate / 1000).toFixed(2) + " Hz" }))
    }
    function transformValue(o) {
        var t = o.logical ? String(o.logical.transform) : "Normal"
        return t === "Normal" ? "normal" : t.replace("_", "")
    }
    function sideOf(o) {
        if (!o.logical)
            return ""
        var others = lit.filter(e => e.name !== o.name).map(e => e.logical)
        if (others.length === 0)
            return ""
        var a = o.logical
        if (others.every(b => a.x >= b.x + b.width))
            return "right"
        if (others.every(b => a.x + a.width <= b.x))
            return "left"
        if (others.every(b => a.y + a.height <= b.y))
            return "above"
        return others.every(b => a.y >= b.y + b.height) ? "below" : ""
    }

    SettingsGroup {
        SettingsRow {
            available: DisplayTrial.pending !== null
            heading: I18n.t("settings.keep_display", { n: DisplayTrial.remaining })
            keywords: ["settings.displays"]
            Row {
                spacing: 8
                ButtonPill {
                    label: I18n.t("settings.keep")
                    onPressed: DisplayTrial.keep()
                }
                ButtonPill {
                    label: I18n.t("settings.revert")
                    onPressed: DisplayTrial.revert()
                }
            }
        }
        SettingsRow {
            available: Backend.lastErrorGroup === "outputs" && Backend.lastError !== ""
            detailText: I18n.t("settings.display_failed")
            keywords: ["settings.displays"]
        }
    }

    Repeater {
        model: view.outputs
        SettingsGroup {
            id: displayGroup
            required property var modelData
            readonly property bool lit: modelData.current_mode !== null

            SettingsRow {
                heading: view.title(displayGroup.modelData.name)
                detailText: [displayGroup.modelData.make, displayGroup.modelData.model].filter(s => s && s !== "Unknown").join(" ")
                keywords: ["settings.displays", "settings.enabled"]
                synonyms: "monitor screen pantalla"
                Switch {
                    label: I18n.t("settings.enabled") + " " + displayGroup.modelData.name
                    visible: view.outputs.length > 1
                    width: visible ? implicitWidth : 0
                    isActive: displayGroup.lit
                    isOccupied: displayGroup.lit && view.lit.length < 2
                    onChange: v => view.set(displayGroup.modelData.name, "enabled", v ? "on" : "off")
                }
            }
            SettingsRow {
                available: displayGroup.lit
                heading: I18n.t("settings.resolution")
                keywords: ["settings.displays", "settings.resolution"]
                synonyms: "resolution refresh rate hz resolución frecuencia"
                SettingsChoice {
                    label: I18n.t("settings.resolution")
                    options: view.modeChoices(displayGroup.modelData)
                    val: displayGroup.lit ? view.modeValue(displayGroup.modelData.modes[displayGroup.modelData.current_mode]) : ""
                    onPick: v => DisplayTrial.start(displayGroup.modelData.name, "mode", v, val)
                }
            }
            SettingsRow {
                available: displayGroup.lit
                heading: I18n.t("settings.scale")
                keywords: ["settings.displays", "settings.scale"]
                synonyms: "scale zoom hidpi escala"
                SettingsSelector {
                    label: I18n.t("settings.scale")
                    options: ["1.0×", "1.25×", "1.5×", "1.75×", "2.0×"]
                    vals: [1, 1.25, 1.5, 1.75, 2]
                    val: displayGroup.modelData.logical ? displayGroup.modelData.logical.scale : 1
                    onPick: v => DisplayTrial.start(displayGroup.modelData.name, "scale", v, val)
                }
            }
            SettingsRow {
                available: displayGroup.lit
                heading: I18n.t("settings.orientation")
                keywords: ["settings.displays", "settings.orientation"]
                synonyms: "rotate transform orientation girar rotar orientación"
                SettingsSelector {
                    label: I18n.t("settings.orientation")
                    options: [I18n.t("settings.normal"), "90°", "180°", "270°"]
                    vals: ["normal", "90", "180", "270"]
                    val: view.transformValue(displayGroup.modelData)
                    onPick: v => DisplayTrial.start(displayGroup.modelData.name, "transform", v, val)
                }
            }
            SettingsRow {
                available: displayGroup.lit && view.lit.length > 1
                heading: I18n.t("settings.arrangement")
                keywords: ["settings.displays", "settings.arrangement"]
                synonyms: "position left right above below posición izquierda derecha"
                SettingsSelector {
                    label: I18n.t("settings.arrangement")
                    options: [I18n.t("settings.left"), I18n.t("settings.right"), I18n.t("settings.above"), I18n.t("settings.below")]
                    vals: ["left", "right", "above", "below"]
                    val: view.sideOf(displayGroup.modelData)
                    onPick: v => view.set(displayGroup.modelData.name, "arrange", v)
                }
            }
        }
    }

    property int temperature: 5400
    function setTemperature(k) {
        temperature = k
        temperatureFile.setText(k + "\n")
        nightLightRestarter.restart()
    }
    FileView {
        id: temperatureFile
        path: Theme.dirName + "/night-temperature"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var k = parseInt(text())
            view.temperature = k >= 2500 && k <= 6000 ? k : 5400
        }
        onLoadFailed: view.temperature = 5400
    }
    Timer {
        id: nightLightRestarter
        interval: 200
        onTriggered: Quickshell.execDetached([Paths.systemctl, "--user", "try-restart", "lucent-night-light"])
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.night_light")
            keywords: ["settings.displays", "settings.night_light"]
            Switch {
                label: I18n.t("settings.night_light")
                isActive: ShellState.nightLightOn
                onChange: v => ShellState.setNightLight(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.temperature")
            detailText: I18n.t("settings.warmer_cooler")
            keywords: ["settings.displays", "settings.night_light", "settings.temperature"]
            Slider {
                width: Theme.letter(220)
                compact: true
                label: I18n.t("settings.temperature")
                paddingColor: Theme.sunAmber

                val: Math.round((view.temperature - 2500) / 35)
                onRelease: v => view.setTemperature(Math.round((2500 + v * 35) / 100) * 100)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.projector")
            detailText: Shortcuts.comboOf("lucent-displays")
            keywords: ["settings.displays", "settings.projector"]
            synonyms: "projector monitor proyector brillo brightness"
            ButtonPill {
                label: I18n.t("action.open")
                onPressed: ShellState.openScreens(view.outputName)
            }
        }
    }    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.record")
            keywords: ["settings.displays", "settings.record"]
            ButtonPill {
                label: I18n.t("action.open")
                onPressed: ShellState.openRecording(view.outputName)
            }
        }
    }
}
