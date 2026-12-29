// SPDX-License-Identifier: GPL-3.0-or-later
// The panels of one display. Each exists only while it is open or closing.

import QtQuick
import Quickshell

Scope {
    id: root

    required property var modelData
    readonly property string label: modelData ? modelData.name : ""

    LazyLoader {
        active: ShellState.panelLive && ShellState.screenName === root.label
        ControlCenter {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.startLive && ShellState.startScreen === root.label
        StartMenu {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.spotlightLive && ShellState.spotlightScreen === root.label
        Spotlight {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.sessionLive && ShellState.sessionScreen === root.label
        PanelSession {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.shortcutsLive && ShellState.shortcutsScreen === root.label
        PanelShortcuts {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.appLive && ShellState.appScreen === root.label
        PanelApp {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.calendarLive && ShellState.calendarScreen === root.label
        CalendarPanel {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.dockMenuLive && ShellState.dockMenuScreen === root.label
        DockMenu {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.trayLive && ShellState.trayScreen === root.label
        PanelTray {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.privacyLive && ShellState.privacyScreen === root.label
        PanelPrivacy {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.recordingLive && ShellState.recordingScreen === root.label
        PanelRecording {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.clipboardLive && ShellState.clipboardScreen === root.label
        ClipboardPanel {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.screensLive && ShellState.screensScreen === root.label
        DisplaysPanel {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.dockHoverLive && ShellState.dockHoverScreen === root.label
        DockPreview {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.captureBarLive && ShellState.captureBarScreen === root.label
        CaptureBar {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.captureLive && ShellState.captureScreen === root.label
        Capture {
            screen: root.modelData
        }
    }

    LazyLoader {
        active: ShellState.osdLive && ShellState.osdScreen === root.label
        Osd {
            screen: root.modelData
            outputName: root.label
        }
    }
}
