// SPDX-License-Identifier: GPL-3.0-or-later

import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {

    Component.onCompleted: {
        Agenda.begin()
        Displays.begin()
        Backend.run(["outputs", "rescue"])
    }
    // Keeps one display lit even after the other one is unplugged.
    Connections {
        target: Quickshell
        function onScreensChanged() { Backend.run(["outputs", "rescue"]) }
    }

    Variants {
        model: Quickshell.screens
        Scope {
            id: byDisplay
            required property var modelData
            LazyLoader {
                active: Entrance.isActive
                EntranceWallpaper {
                    screen: byDisplay.modelData
                }
            }
        }
    }
    Variants {
        model: Quickshell.screens
        TopBar {}
    }
    Variants {
        model: Quickshell.screens
        Dock {}
    }

    Variants {
        model: Quickshell.screens
        ScreenPanels {}
    }

    Notifications {
        id: notifications
    }

    IpcHandler {
        target: "spotlight"
        function toggle(request: string): void {
            ShellState.toggleSpotlight(ShellState.activeScreen(), request)
        }
        function close(): void {
            ShellState.closeSpotlight()
        }
    }

    LazyLoader {
        active: ShellState.settingsOpen
        SettingsWindow {}
    }
    IpcHandler {
        target: "session"
        function toggle(): void {
            ShellState.toggleSession(ShellState.activeScreen())
        }
    }

    IpcHandler {
        target: "settings"
        function open(section: string): void {
            ShellState.openSettings(section)
        }
        function close(): void {
            ShellState.closeSettings()
        }
    }
    IpcHandler {
        target: "shortcuts"
        function toggle(): void {
            ShellState.toggleShortcuts(ShellState.activeScreen())
        }
        function close(): void {
            ShellState.closeShortcuts()
        }
    }
    IpcHandler {
        target: "recording"
        function panel(): void {
            ShellState.toggleRecording(ShellState.activeScreen())
        }
        function refresh(): void {
            ShellState.reloadRecording()
        }
    }
    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            ShellState.toggleClipboard(ShellState.activeScreen())
        }
        function close(): void {
            ShellState.closeClipboard()
        }
    }
    IpcHandler {
        target: "displays"
        function toggle(): void {
            ShellState.toggleScreens(ShellState.activeScreen())
        }
        function open(): void {
            ShellState.openScreens(ShellState.activeScreen())
        }
        function close(): void {
            ShellState.closeScreens()
        }
        function refresh(): void {
            Displays.refreshAll()
        }
    }
    IpcHandler {
        target: "osd"
        function level(kindName: string, val: int): void {
            ShellState.displayOsd(kindName, val)
        }

        function limit(kindName: string, val: int, side: int): void {
            ShellState.displayOsd(kindName, val, side > 0 ? 1 : -1)
        }
        function profile(from: int, to: int): void {
            ShellState.displayProfile(from, to)
        }
    }
    IpcHandler {
        target: "music"
        function previous(): void {
            ShellState.goingBack()
        }
    }
    HintCapture {}

    IpcHandler {
        target: "capture"
        function bar(): bool {
            ShellState.toggleCaptureBar(ShellState.activeScreen())
            return true
        }

        function window(choosing: bool, who: string): void {
            if (choosing)
                ShellState.choosingWho = who
            else if (who !== ShellState.choosingWho)
                return
            ShellState.choosingWindow = choosing ? ShellState.activeScreen() : ""
        }
        function prepare(): bool {
            return ShellState.hideCapture()
        }
        function done(fileName: string, zone: string): void {
            ShellState.displayCapture(fileName, zone)
        }
    }
    IpcHandler {
        target: "dock"
        function focus(): void {
            ShellState.focusDock(ShellState.activeScreen())
        }
        function close(): void {
            ShellState.releaseDockFocus()
        }
    }
    IpcHandler {
        target: "notifications"
        function toggle(): void {
            ShellState.toggleNotifications(ShellState.activeScreen())
        }
        function focus(): void {
            notifications.focusPopups()
        }
    }
}
