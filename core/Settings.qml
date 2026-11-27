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

    // Motion (Vesta's own surfaces only): speed multiplier 0.5-2, and
    // reduce motion = appear and disappear instantly.
    property alias motionSpeed: adapter.motionSpeed
    property alias reduceMotion: adapter.reduceMotion
    // A mode's sprite figure (ModeDef.figures): pack and skin ids ("" = the
    // first built), and its size (1, 1.5, 2). Named for the switch, where it
    // first appeared; every sprite animation uses them.
    property alias switchFigure: adapter.switchFigure
    property alias switchSkin: adapter.switchSkin
    property alias switchSize: adapter.switchSize
    // The chance (0..1) the figure shows up when a panel opens.
    property alias figureChance: adapter.figureChance
    // The chance (0..0.5, clamped when read) each minute that the mode's
    // visitor drops in (components/visitor).
    property alias visitChance: adapter.visitChance
    // The mode's sounds (ModeDef.sounds, core/Sounds.qml): on/off, and
    // their volume 0..1 (clamped when read).
    property alias modeSounds: adapter.modeSounds
    property alias modeSoundVolume: adapter.modeSoundVolume
    // Cursor size in px for every mode's cursor (services/ModeLook);
    // 0 = Hyprland's own (HYPRCURSOR_SIZE / XCURSOR_SIZE from its config).
    property alias cursorSize: adapter.cursorSize
    // The cursor theme chosen for a mode: { mode: theme }. A mode not in
    // it (or "") has its own: the mode's, or in Normal yours.
    property alias modeCursors: adapter.modeCursors
    // The window frame chosen for a mode (ModeDef.windowFrames): { mode: id }.
    // A mode not in it has its first frame; "none" = no frame.
    property alias modeFrames: adapter.modeFrames
    // Overview grid (components/overview): "auto" or "fixed", and the fixed
    // grid's columns and rows. Read through normalize() in overview.js.
    property alias overviewGridMode: adapter.overviewGridMode
    property alias overviewGridCols: adapter.overviewGridCols
    property alias overviewGridRows: adapter.overviewGridRows
    // Alt+Tab's starting scope: "all" (this monitor) or "workspace". Read
    // through normalize() in overview.js.
    property alias altTabScope: adapter.altTabScope
    // Hot corners (components/hotcorners): an object of corner -> { action,
    // arg }; {} = the defaults. Read through normalizeCorners() in hotcorners.js.
    property alias hotCorners: adapter.hotCorners
    // Background apps (components/specials): [{ name, command, class }], always
    // written whole. Read through normalizeApps() in specials.js.
    property alias specialApps: adapter.specialApps
    // Phone (components/phone): its own wallpaper ("" = the desktop's), and
    // whether the Music app may look lyrics up on lrclib.net.
    // Normal's phone wallpaper from before modes had their own.
    property alias phoneWallpaper: adapter.phoneWallpaper
    // Per mode (mode -> path / bool): see PhonePanel.
    property alias phoneWallpapers: adapter.phoneWallpapers
    property alias phoneDims: adapter.phoneDims
    property alias lyricsOnline: adapter.lyricsOnline
    // How many times an alarm may snooze (by hand or unanswered) before it
    // gives up and leaves a "Missed alarm" notice; 0 = forever.
    property alias alarmSnoozeLimit: adapter.alarmSnoozeLimit
    // Weather: the city picked in Settings → Phone ("" = none; its name as
    // shown, and where it is) and "c" or "f".
    property alias weatherPlace: adapter.weatherPlace
    property alias weatherLat: adapter.weatherLat
    property alias weatherLon: adapter.weatherLon
    property alias weatherUnits: adapter.weatherUnits
    // The Notes app's folder ("" = ~/.local/share/vesta/notes).
    property alias notesFolder: adapter.notesFolder
    // Camera: where screenshots and recordings go ("" = ~/Pictures/Screenshots
    // and ~/Videos/Recordings), and which sound a recording takes in.
    property alias screenshotsFolder: adapter.screenshotsFolder
    property alias recordingsFolder: adapter.recordingsFolder
    property alias recordMic: adapter.recordMic
    property alias recordDesktop: adapter.recordDesktop
    // Bar: "top" or "bottom"; 24-hour clock; seconds on the clock; which
    // items sit left, center and right ({ left, center, right }, lists of
    // names; {} = the default bar). barHidden is the older list of hidden
    // items, only read until barLayout is first saved.
    property alias barPosition: adapter.barPosition
    property alias clock24h: adapter.clock24h
    property alias clockSeconds: adapter.clockSeconds
    property alias barLayout: adapter.barLayout
    property alias barHidden: adapter.barHidden
    // Notification popups: "top-center", "top-right", "top-left",
    // "bottom-right" or "bottom-left"; seconds before a popup goes away.
    property alias notifPosition: adapter.notifPosition
    property alias notifTimeout: adapter.notifTimeout
    // Do not disturb: a daily window ("HH:MM", may wrap midnight), also on
    // while a window is fullscreen; app names whose notifications stay quiet.
    property alias dndSchedule: adapter.dndSchedule
    property alias dndFrom: adapter.dndFrom
    property alias dndTo: adapter.dndTo
    property alias dndFullscreen: adapter.dndFullscreen
    property alias mutedApps: adapter.mutedApps
    // Shell commands for suspend and hibernate.
    property alias suspendCommand: adapter.suspendCommand
    property alias hibernateCommand: adapter.hibernateCommand
    // Shell commands that end the session (power screen); "" = the default
    // (services/lib/power.js, through hyprshutdown).
    property alias shutdownCommand: adapter.shutdownCommand
    property alias rebootCommand: adapter.rebootCommand
    property alias logoutCommand: adapter.logoutCommand
    // Seconds an option on the power screen is held before it runs (0.2-5).
    property alias powerHold: adapter.powerHold
    // Night light: temperature in kelvin (2500-6500) and a daily window.
    property alias nightLightTemp: adapter.nightLightTemp
    property alias nightLightSchedule: adapter.nightLightSchedule
    property alias nightLightFrom: adapter.nightLightFrom
    property alias nightLightTo: adapter.nightLightTo
    // Hyprland options Settings changed: { key: { value, base } }, where base
    // is what the user's own config had.
    property alias hyprOverrides: adapter.hyprOverrides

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
            property real motionSpeed: 1
            property bool reduceMotion: false
            property string switchFigure: ""
            property string switchSkin: ""
            property real switchSize: 1
            property real figureChance: 1
            property real visitChance: 0.1
            property bool modeSounds: true
            property real modeSoundVolume: 0.5
            property int cursorSize: 0
            property var modeCursors: ({})
            property var modeFrames: ({})
            property string barPosition: "top"
            property bool clock24h: true
            property bool clockSeconds: false
            property var barLayout: ({})
            property var barHidden: []
            property string notifPosition: "top-center"
            property real notifTimeout: 5
            property bool dndSchedule: false
            property string dndFrom: "22:00"
            property string dndTo: "07:00"
            property bool dndFullscreen: false
            property var mutedApps: []
            property string suspendCommand: "systemctl suspend"
            property string hibernateCommand: "systemctl hibernate"
            property string shutdownCommand: ""
            property string rebootCommand: ""
            property string logoutCommand: ""
            property real powerHold: 1
            property int nightLightTemp: 4500
            property bool nightLightSchedule: false
            property string nightLightFrom: "20:00"
            property string nightLightTo: "07:00"
            property var hyprOverrides: ({})
            // Overview grid: "auto" (fits the windows) or "fixed" (cols x rows).
            property string overviewGridMode: "auto"
            // Fixed grid columns (1-6).
            property int overviewGridCols: 3
            // Fixed grid rows (1-4).
            property int overviewGridRows: 2
            // Alt+Tab offers windows of "all" workspaces or just this "workspace".
            property string altTabScope: "all"
            // Hot corners: { topLeft, topRight, bottomLeft, bottomRight } of { action, arg }; {} = the defaults.
            property var hotCorners: ({})
            // Background apps: [{ name, command, class }].
            property var specialApps: []
            property string phoneWallpaper: ""
            property var phoneWallpapers: ({})
            property var phoneDims: ({})
            property bool lyricsOnline: true
            property int alarmSnoozeLimit: 3
            property string weatherPlace: ""
            property real weatherLat: 0
            property real weatherLon: 0
            property string weatherUnits: "c"
            property string notesFolder: ""
            property string screenshotsFolder: ""
            property string recordingsFolder: ""
            property bool recordMic: false
            property bool recordDesktop: true
        }
    }
}
