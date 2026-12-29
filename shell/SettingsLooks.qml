// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    idx: 0
    heading: I18n.t("settings.looks")

    property bool nightSlot: Theme.night
    property var ownWallpapers: []
    readonly property string pick: nightSlot ? Theme.chosenNightWallpaper : Theme.chosenDayWallpaper
    readonly property string fallbackId: nightSlot ? "builtin:valencia-night" : "builtin:day"
    readonly property bool customDefault: nightSlot ? Paths.nightWallpaper !== Paths.valenciaNight
                                                    : Paths.dayWallpaper !== Paths.bundledDay
    readonly property var wallpaperChoices: {
        var list = customDefault ? [{ id: "", label: I18n.t("settings.wallpaper_default"),
                                      path: nightSlot ? Paths.nightWallpaper : Paths.dayWallpaper }] : []
        list.push({ id: "builtin:day", label: I18n.t("settings.wallpaper_mist"), path: Paths.bundledDay },
                  { id: "builtin:night", label: I18n.t("settings.wallpaper_night"), path: Paths.bundledNight },
                  { id: "builtin:valencia-day", label: I18n.t("settings.wallpaper_valencia_day"), path: Paths.valenciaDay },
                  { id: "builtin:valencia-night", label: I18n.t("settings.wallpaper_valencia_night"), path: Paths.valenciaNight })
        return list.concat(ownWallpapers.map(path => ({ id: path, label: wallpaperName(path), path: path })))
    }
    function wallpaperName(path) {
        var m = path.match(/wallpapers\/([^\/]+)\/contents\//)
        return m ? m[1] : path.replace(/^.*\//, "").replace(/\.[^.]+$/, "")
    }
    Process {
        command: [Paths.lucentPanel, "wallpapers"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: view.ownWallpapers = text.split("\n").filter(l => l !== "")
        }
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.mode")
            keywords: ["settings.looks", "settings.mode", "cc.day", "cc.night", "settings.auto"]
            synonyms: "dark light oscuro claro día noche tema modo"
            SettingsSelector {
                label: I18n.t("settings.mode")
                options: [I18n.t("cc.day"), I18n.t("cc.night"), I18n.t("settings.auto")]
                vals: ["day", "night", "auto"]
                val: ShellState.chosenMode
                onPick: v => ShellState.setMode(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.palette")
            keywords: ["settings.looks", "settings.palette", "palette.wallpaper"]
            synonyms: "colour color accent dynamic paleta acento dinámica"
            below: true
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: [["clear-sky", I18n.t("palette.clear_sky")], ["lagoon", I18n.t("palette.lagoon")], ["meadow", I18n.t("palette.meadow")],
                            ["aurora", I18n.t("palette.aurora")], ["nebula", I18n.t("palette.nebula")], ["wallpaper", I18n.t("palette.wallpaper")]]
                    SettingsOrb {
                        required property var modelData
                        label: modelData[1]
                        readonly property var colours: Theme.palettes[modelData[0]]
                        tone: colours ? colours[Theme.night ? 1 : 0][3] : Theme.orbNormal
                        skin: colours ? "" : (Theme.night ? Theme.nightPicture : Theme.dayPicture)
                        selected: Theme.palette === modelData[0]
                        onPressed: Theme.setPalette(modelData[0])
                    }
                }
            }
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.bar")
            keywords: ["settings.looks", "settings.bar", "settings.capsule", "settings.edge", "settings.straight"]
            SettingsSelector {
                label: I18n.t("settings.bar")
                options: [I18n.t("settings.capsule"), I18n.t("settings.edge"), I18n.t("settings.straight")]
                vals: ["capsule", "edge", "straight"]
                val: Theme.bar
                onPick: v => Theme.setBar(v)
            }
        }

        SettingsRow {
            keywords: ["settings.looks", "settings.bar"]
            below: true
            Item {
                width: parent.width
                height: 46
                Rectangle {
                    x: Theme.bar === "capsule" ? 8 : 0
                    y: Theme.bar === "capsule" ? 6 : 0
                    width: parent.width - 2 * x
                    height: 32
                    radius: Theme.bar === "capsule" ? 16 : 0
                    color: Qt.alpha(Theme.waterMid, Theme.barOpacity)
                    border.width: 1
                    border.color: Theme.glassEdge
                    bottomLeftRadius: Theme.bar === "edge" ? 14 : radius
                    bottomRightRadius: Theme.bar === "edge" ? 14 : radius
                    Rectangle {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 16
                        height: 16
                        radius: 8
                        color: Theme.primary
                    }
                    Label {
                        anchors.centerIn: parent
                        kindName: "meta"
                        color: Theme.text
                        text: "12:00"
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8
                        IcoGlyph { width: 14; height: 14; kindName: "wifi" }
                        IcoGlyph { width: 14; height: 14; kindName: "sun" }
                    }
                }
            }
        }
        SettingsRow {
            heading: I18n.t("settings.clarity")
            detailText: Theme.reduceTransparency ? I18n.t("settings.clarity_off") : ""
            keywords: ["settings.looks", "settings.clarity"]
            synonyms: "glass clarity opacity transparency cristal claridad opacidad transparencia"
            below: true
            Slider {
                width: parent.width
                compact: true
                enabled: !Theme.reduceTransparency
                opacity: enabled ? 1 : 0.55
                label: I18n.t("settings.clarity")
                val: Theme.glassClarity
                onMove: v => Theme.showGlassClarity(v)
                onRelease: v => Theme.setGlassClarity(v)
            }
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.wallpaper")
            keywords: ["settings.looks", "settings.wallpaper"]
            synonyms: "background picture day night valencia fondo imagen"
            SettingsSelector {
                label: I18n.t("settings.wallpaper")
                options: [I18n.t("cc.day"), I18n.t("cc.night")]
                vals: [false, true]
                val: view.nightSlot
                onPick: v => view.nightSlot = v
            }
        }
        SettingsRow {
            keywords: ["settings.looks", "settings.wallpaper"]
            below: true
            Flow {
                width: parent.width
                spacing: 6
                Repeater {
                    model: view.wallpaperChoices
                    SettingsOrb {
                        required property var modelData
                        label: modelData.label
                        picture: modelData.path
                        selected: view.pick === modelData.id
                            || (view.pick === "" && !view.customDefault && modelData.id === view.fallbackId)
                        onPressed: Theme.setWallpaper(view.nightSlot, modelData.id)
                    }
                }
            }
        }
        SettingsRow {
            heading: I18n.t("settings.text_size")
            keywords: ["settings.looks", "settings.text_size"]
            synonyms: "text size font scale texto tamaño letra"
            SettingsSelector {
                label: I18n.t("settings.text_size")
                options: ["90 %", "100 %", "115 %", "130 %"]
                vals: Theme.textScales
                val: Theme.textScale
                onPick: v => Theme.setTextScale(v)
            }
        }
    }
}
