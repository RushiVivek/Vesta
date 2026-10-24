import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.core
import qs.services
import "../../services/lib/idle.js" as I

// The battery rules, while discharging: power saver below a level (undone
// on charging), a low warning, and at critical a warning then — after a
// 60 s grace that plugging in cancels — hibernate or suspend. Each fires
// once per discharge (lib/idle.js batteryStep).
Item {
    id: root

    property var state: ({ lowDone: false, criticalDone: false, saverDone: false, savedProfile: "" })

    // A reading: the battery's level and whether it's charging.
    // "Charging" here means plugged in: a battery that's plugged in but not
    // charging yet (pending, full, unknown) must not count as running down.
    readonly property bool pluggedIn: !UPower.onBattery
    readonly property var reading: ({ percent: Battery.percent, pluggedIn: root.pluggedIn })
    onReadingChanged: evaluate()
    Component.onCompleted: evaluate()

    function evaluate() {
        if (Battery.present)
            feed(Battery.percent, root.pluggedIn);
    }

    // One reading through the rules.
    function feed(percent: int, charging: bool) {
        const r = I.batteryStep(state, { percent: percent, charging: charging, profile: PowerProfile.profile }, Settings);
        state = r.state;
        for (const action of r.actions)
            act(action, r.restoreTo, percent);
    }

    function act(action: string, restoreTo: string, percent: int) {
        switch (action) {
        case "saver":
            PowerProfile.set("power-saver");
            break;
        case "restore":
            PowerProfile.set(restoreTo);
            break;
        case "low":
            notify("normal", "Battery low", percent + " % left");
            break;
        case "critical": {
            const what = Settings.batteryCriticalAction;
            if (what === "hibernate" || what === "suspend") {
                notify("critical", "Battery critical", percent + " % left. " + (what === "hibernate" ? "Hibernating" : "Suspending") + " in 60 s unless you plug in.");
                grace.restart();
            } else {
                notify("critical", "Battery critical", percent + " % left. Plug in now.");
            }
            break;
        }
        case "cancelCritical":
            grace.stop();
            break;
        }
    }

    function notify(urgency: string, title: string, body: string) {
        Quickshell.execDetached(["notify-send", "-u", urgency, "-a", "Vesta", title, body]);
    }

    Timer {
        id: grace
        interval: 60000
        // Asked again once the lock is up: plugged in meanwhile, or the
        // action changed to "none", calls it off.
        onTriggered: Session.sleep(Settings.batteryCriticalAction, () => root.state.criticalDone && !root.pluggedIn)
    }
}
