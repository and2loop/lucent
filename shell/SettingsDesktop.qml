// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick

SettingsSection {
    id: view

    property string outputName: ""
    idx: 4
    heading: I18n.t("settings.desktop")

    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.reduce_motion")
            keywords: ["settings.desktop", "settings.reduce_motion"]
            Switch {
                label: I18n.t("settings.reduce_motion")
                isActive: Theme.reduceMotion
                onChange: v => Theme.setReduceMotion(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.reduce_transparency")
            keywords: ["settings.desktop", "settings.reduce_transparency"]
            Switch {
                label: I18n.t("settings.reduce_transparency")
                isActive: Theme.reduceTransparency
                onChange: v => Theme.setReduceTransparency(v)
            }
        }
        SettingsRow {
            heading: I18n.t("settings.animations")
            keywords: ["settings.desktop", "settings.animations"]
            Switch {
                label: I18n.t("settings.animations")
                isActive: !Theme.noWindowAnimations
                onChange: v => Theme.setWindowAnimations(v)
            }
        }
    }
    SettingsGroup {
        SettingsRow {
            heading: I18n.t("settings.dock")
            detailText: Shortcuts.comboOf("lucent-dock")
            keywords: ["settings.desktop", "settings.dock"]
            ButtonPill {
                label: I18n.t("settings.dock_focus")
                onPressed: ShellState.focusDock(view.outputName)
            }
        }
    }
}
