// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick

SettingsSection {
    id: view

    property string outputName: ""
    idx: 2
    heading: I18n.t("settings.network")

    SettingsGroup {
        SettingsRow {
            heading: "Wi-Fi"
            keywords: ["settings.network"]
            synonyms: "wifi wi-fi red internet network"
            ButtonPill {
                label: I18n.t("action.open")
                onPressed: ShellState.open("wifi", view.outputName)
            }
        }
        SettingsRow {
            heading: "Bluetooth"
            keywords: ["settings.network"]
            synonyms: "bluetooth"
            ButtonPill {
                label: I18n.t("action.open")
                onPressed: ShellState.open("bluetooth", view.outputName)
            }
        }
    }
}
