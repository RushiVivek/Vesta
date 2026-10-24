import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.UPower
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/idle.js" as I

// The idle steps: screensaver + lock, screens off, sleep. Each is its own
// IdleMonitor, so any input resets all three. Apps' own idle inhibitors
// (a browser playing video) count, as do caffeine and smart caffeine.
Item {
    id: root

    // hypridle does the idle steps when it runs (HypridleWatch).
    property bool standDown: false

    readonly property var times: I.stages(Settings, UPower.onBattery)
    readonly property bool fullscreen: Hyprland.monitors.values.some(m => m.activeWorkspace?.hasFullscreen ?? false)
    readonly property var paused: I.pause({
        caffeine: Caffeine.on,
        fullscreen: root.fullscreen,
        smartFullscreen: Settings.smartCaffeineFullscreen,
        playing: Media.playing,
        smartMedia: Settings.smartCaffeineMedia,
        lidStaysAwake: Caffeine.lidStaysAwake
    })
    readonly property bool active: !standDown && !paused.all

    // Sleep set to the same moment as the lock: the sleep step locks (and
    // waits for it) by itself; a screensaver started alongside would race it.
    readonly property bool sleepTakesLock: times.sleep > 0 && times.sleep === times.lock && !paused.sleep

    IdleMonitor {
        enabled: root.active && root.times.lock > 0
        timeout: Math.max(1, root.times.lock)
        respectInhibitors: true
        onIsIdleChanged: if (isIdle && !root.sleepTakesLock) Session.saver()
    }

    // Screens come back on with the first input after they went off.
    IdleMonitor {
        id: screenOff
        enabled: root.active && root.times.screenOff > 0
        timeout: Math.max(1, root.times.screenOff)
        respectInhibitors: true
        onIsIdleChanged: Session.screens(!isIdle)
    }

    // Still idle once the lock is up? Moving the mouse meanwhile calls the
    // sleep off.
    IdleMonitor {
        id: sleepStep
        enabled: root.active && !root.paused.sleep && root.times.sleep > 0
        timeout: Math.max(1, root.times.sleep)
        respectInhibitors: true
        onIsIdleChanged: {
            if (isIdle)
                Session.sleep(Settings.idleSleepAction, () => sleepStep.isIdle && sleepStep.enabled);
        }
    }
}
