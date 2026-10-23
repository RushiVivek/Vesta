pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The user's choices, kept in ~/.config/vesta/settings.json. Editing that
// file by hand takes effect immediately; changing a property here saves it.
Singleton {
    id: root

    property alias mode: adapter.mode
    // "wallpaper" = colours generated from the wallpaper; otherwise a palette
    // family from palettes/ (e.g. "gruvbox").
    property alias normalPalette: adapter.normalPalette
    // "dark" (default) or "light": which version of the palette to use.
    property alias scheme: adapter.scheme
    // Darwan lockscreen theme Normal mode switches to; "" = leave Darwan's
    // own choice alone.
    property alias normalLockTheme: adapter.normalLockTheme
    // Night light (warmer screen) on or off; re-applied at start.
    property alias nightLight: adapter.nightLight

    // Idle (components/idle): minutes from the start of idling, decimals
    // allowed, 0 = never. Plugged in only locks.
    property alias idleAcLock: adapter.idleAcLock
    property alias idleBatteryLock: adapter.idleBatteryLock
    property alias idleBatteryScreenOff: adapter.idleBatteryScreenOff
    property alias idleBatterySleep: adapter.idleBatterySleep
    // "suspend" or "hibernate", for the idle sleep and for closing the lid.
    property alias idleSleepAction: adapter.idleSleepAction
    property alias lidAction: adapter.lidAction
    // Stay awake by itself while a window is fullscreen / media plays.
    property alias smartCaffeineFullscreen: adapter.smartCaffeineFullscreen
    property alias smartCaffeineMedia: adapter.smartCaffeineMedia
    // Battery rules, in percent (0 = never), while discharging.
    property alias batteryPowerSaverBelow: adapter.batteryPowerSaverBelow
    property alias batteryLow: adapter.batteryLow
    property alias batteryCritical: adapter.batteryCritical
    // "hibernate", "suspend" or "none", 60 s after the critical warning.
    property alias batteryCriticalAction: adapter.batteryCriticalAction

    // False until the file has been read. Values change from their defaults
    // to the saved ones at that moment, which is startup, not a user change.
    property bool ready: false

    FileView {
        path: Paths.configDir + "/settings.json"
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.ready = true
        // First run: write the defaults so the user has a file to edit.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                writeAdapter();
            root.ready = true;
        }

        JsonAdapter {
            id: adapter
            property string mode: "normal"
            property string normalPalette: "wallpaper"
            property string scheme: "dark"
            property string normalLockTheme: ""
            property bool nightLight: false
            property real idleAcLock: 10
            property real idleBatteryLock: 5
            property real idleBatteryScreenOff: 7
            property real idleBatterySleep: 15
            property string idleSleepAction: "suspend"
            property string lidAction: "suspend"
            property bool smartCaffeineFullscreen: true
            property bool smartCaffeineMedia: false
            property int batteryPowerSaverBelow: 20
            property int batteryLow: 15
            property int batteryCritical: 5
            property string batteryCriticalAction: "hibernate"
        }
    }
}
