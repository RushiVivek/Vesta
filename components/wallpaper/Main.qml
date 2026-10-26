import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Wallpaper picker: commands for keybinds:
//   qs -c vesta ipc call wallpaper toggle
Scope {
    // Singletons start on first use: read the settings and state at startup.
    readonly property var settings: WallpaperSettings
    readonly property var state: WallpaperState

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            WallpaperPanel.toggle();
        }
    }
}
