pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/schedule.js" as Schedule

// A warmer screen through hyprsunset, which applies the tint for as long as
// it runs. On/off is a setting, so it comes back after a restart.
Singleton {
    id: root

    readonly property int temperature: Settings.nightLightTemp
    property bool available: false
    readonly property bool on: Settings.nightLight

    function toggle() {
        Settings.nightLight = !Settings.nightLight;
    }

    // hyprsunset outlives the shell (stopping qs doesn't stop it), and a
    // second one can't take over the tint. So any running hyprsunset is
    // stopped first, every time: at start and on every change, then ours
    // starts if night light is on. Vesta owns the night light.
    readonly property bool wanted: available && on
    onWantedChanged: apply()

    // A new temperature while on restarts hyprsunset with it.
    onTemperatureChanged: {
        if (wanted)
            apply();
    }

    function apply() {
        sunset.running = false;
        clear.running = true;
    }

    Process {
        id: clear
        command: ["pkill", "-x", "hyprsunset"]
        onExited: {
            if (root.wanted)
                sunset.running = true;
        }
    }

    Process {
        id: sunset
        command: ["hyprsunset", "-t", String(root.temperature)]
    }

    // The schedule: night light goes on at "from" and off at "to"; a manual
    // toggle holds until the next of those. The clock is looked at every
    // 30 s while the schedule is on (Schedule.poll says why), and only once
    // settings.json is loaded. A start (or a schedule change) applies the
    // current state at once, so a restart inside the window turns it back on.
    property var lastInWindow: null

    function pollSchedule() {
        if (!Settings.ready || !Settings.nightLightSchedule)
            return;
        const p = Schedule.poll(lastInWindow, Settings.nightLightFrom, Settings.nightLightTo, new Date());
        lastInWindow = p.last;
        if (p.set !== null)
            Settings.nightLight = p.set;
    }

    function scheduleChanged() {
        lastInWindow = null;
        pollSchedule();
    }

    Timer {
        interval: 30000
        repeat: true
        running: Settings.ready && Settings.nightLightSchedule
        onTriggered: root.pollSchedule()
    }

    Connections {
        target: Settings
        function onReadyChanged() { root.scheduleChanged(); }
        function onNightLightScheduleChanged() { root.scheduleChanged(); }
        function onNightLightFromChanged() { root.scheduleChanged(); }
        function onNightLightToChanged() { root.scheduleChanged(); }
    }

    Component.onCompleted: scheduleChanged()

    // Without hyprsunset there's no night light; the tile hides. Looked for
    // at start, and again whenever quick settings opens while it's still
    // missing, so installing it later shows the tile without a restart.
    Process {
        id: check
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => {
            root.available = code === 0;
            root.apply();
        }
    }

    Connections {
        target: QuickSettings
        function onOpenChanged() {
            if (QuickSettings.open && !root.available && !check.running)
                check.running = true;
        }
    }
}
