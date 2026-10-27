import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import qs.services

// Wallpaper picker: commands for keybinds:
//   qs -c vesta ipc call wallpaper toggle
//   qs -c vesta ipc call wallpaper set <path or name in the active folder>
//   qs -c vesta ipc call wallpaper random
//   qs -c vesta ipc call wallpaper current
Scope {
    // Singletons start on first use: read the settings and state at startup.
    readonly property var settings: WallpaperSettings
    readonly property var state: WallpaperState
    readonly property var wallpaper: Wallpaper
    readonly property var folder: WallpaperFolder

    PickerWindow {}

    // A path, or a bare name inside the active profile's folder. "" for
    // anything that could leave that folder (a name with / or ..).
    function resolve(name: string): string {
        if (name.split("/").indexOf("..") >= 0)
            return "";
        if (name.startsWith("/") || name.startsWith("~"))
            return name.replace(/^~(?=\/|$)/, Quickshell.env("HOME"));
        if (name === "" || name === "." || name.indexOf("/") >= 0)
            return "";
        return WallpaperSettings.activeFolder + "/" + name;
    }

    IpcHandler {
        target: "wallpaper"

        function toggle(): void {
            WallpaperPanel.toggle();
        }

        function settings(): void {
            WallpaperPanel.show("settings");
        }

        function set(name: string): void {
            const path = resolve(name);
            if (path === "") {
                console.warn("Wallpaper: not a wallpaper name: " + name);
                Wallpaper.failed("Not a wallpaper name: " + name);
            } else {
                Wallpaper.set(path, "");
            }
        }

        function random(): void {
            Wallpaper.random();
        }

        function current(): string {
            return Wallpaper.current;
        }
    }

    // The picker closes after a set when the setting says so; the service
    // itself stays free of windows.
    Connections {
        target: Wallpaper

        function onDone(path: string): void {
            if (WallpaperSettings.s.closeOnSet)
                WallpaperPanel.close();
        }
    }

    // A light/dark change recolours the current wallpaper. Not at startup:
    // the scheme only counts once settings.json has been read, and the first
    // value read is just remembered.
    property string seenMode: ""

    function noteMode() {
        if (!Settings.ready)
            return;
        const m = Settings.scheme === "light" ? "light" : "dark";
        if (seenMode !== "" && m !== seenMode)
            Wallpaper.rematugen();
        seenMode = m;
    }

    Connections {
        target: Settings

        function onReadyChanged(): void {
            noteMode();
        }

        function onSchemeChanged(): void {
            noteMode();
        }
    }

    Component.onCompleted: noteMode()
}
