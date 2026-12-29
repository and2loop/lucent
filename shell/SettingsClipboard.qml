// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Io

SettingsSection {
    id: view

    property string outputName: ""
    idx: 7
    heading: I18n.t("settings.clipboard")

    property string retention: "7d"
    property bool confirming: false
    FileView {
        path: Theme.dirName + "/clipboard.conf"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            var m = text().match(/^\s*expiry\s*=\s*([^#\s]+)/m)
            view.retention = m ? m[1] : "7d"
        }
        onLoadFailed: view.retention = "7d"
    }
    Timer {
        running: view.confirming
        interval: 4000
        onTriggered: view.confirming = false
    }

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.save_history")
            keywords: ["settings.clipboard", "settings.save_history"]
            SettingsSelector {
                label: I18n.t("settings.save_history")
                options: [I18n.t("settings.days", { n: 7 }), I18n.t("settings.days", { n: 30 }), I18n.t("settings.session")]
                vals: ["7d", "30d", "session"]
                val: view.retention
                onPick: v => {
                    view.retention = v
                    ShellState.enqueueClipboard(["retention", v])
                }
            }
        }
        SettingsRow {
            heading: I18n.t("settings.clear_history")
            detailText: view.confirming ? I18n.t("clipboard.pinned_remain") : ""
            keywords: ["settings.clipboard", "settings.clear_history"]
            ButtonPill {
                label: I18n.t(view.confirming ? "clipboard.confirm" : "clipboard.clear")
                onPressed: {
                    if (view.confirming)
                        ShellState.enqueueClipboard(["clear"])
                    view.confirming = !view.confirming
                }
            }
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.privacy")
            detailText: Privacy.inUse || ShellState.microphoneInUse ? "" : I18n.t("settings.privacy_free")
            keywords: ["settings.clipboard", "settings.privacy"]
            ButtonPill {
                label: I18n.t("action.open")
                enabled: Privacy.inUse
                onPressed: ShellState.openPrivacy(view.outputName)
            }
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.weather_ip")
            detailText: I18n.t(Weather.locationManual ? "settings.weather_manual" : "settings.weather_providers")
            keywords: ["settings.clipboard", "settings.weather_ip", "cal.weather"]
            synonyms: "weather location ip geolocation privacy tiempo ubicacion ubicación privacidad"
            Switch {
                label: I18n.t("settings.weather_ip")
                isActive: Weather.byIp
                onChange: v => Weather.setByIp(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.city")
            detailText: Weather.searching ? I18n.t("settings.city_searching")
                : Weather.cityError !== "" ? I18n.t("settings.city_" + Weather.cityError)
                : (Weather.locationManual ? Weather.label : "")
            keywords: ["settings.clipboard", "settings.city", "cal.weather"]
            synonyms: "weather location town tiempo ubicacion ubicación ciudad localidad"
            Row {
                spacing: 8
                Rectangle {
                    width: Theme.letter(160)
                    height: Math.max(30, Theme.letter(30))
                    radius: height / 2
                    color: Theme.tooltip
                    border.width: 1
                    border.color: city.activeFocus ? Theme.indicator : Theme.controlBorder
                    TextInput {
                        id: city
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        activeFocusOnTab: true
                        maximumLength: 60
                        readOnly: Weather.searching
                        color: Theme.text
                        selectionColor: Theme.aeroBlue
                        selectedTextColor: Theme.textOnAccent
                        selectByMouse: true
                        font.family: Paths.fontName
                        font.pixelSize: Theme.bodySize
                        Accessible.name: I18n.t("settings.city")
                        onAccepted: {
                            Weather.searchCity(text)
                            clear()
                        }
                    }
                }
                ButtonPill {
                    visible: Weather.locationManual
                    label: I18n.t("settings.city_clear")
                    onPressed: Weather.clearCity()
                }
            }
        }
    }
    Component.onCompleted: Weather.begin()
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.dnd_cast")
            keywords: ["settings.clipboard", "settings.dnd_cast", "cc.do_not_disturb"]
            synonyms: "do not disturb screen share recording notifications no molestar compartir grabar notificaciones"
            Switch {
                label: I18n.t("settings.dnd_cast")
                isActive: ShellState.dndOnCast
                onChange: v => ShellState.setDndOnCast(v)
            }
        }
    }
}
