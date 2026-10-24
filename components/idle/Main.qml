import QtQuick
import Quickshell

// Idle and power: locks, turns screens off and sleeps when you leave the
// computer, answers `loginctl lock-session`, locks before every sleep, takes
// the lid over and runs the battery rules. No UI of its own; its switches
// are on quick settings' "Stay awake" page. See docs/components/idle.md.
Scope {
    HypridleWatch {
        id: hypridle
    }

    IdleSteps {
        standDown: hypridle.running
    }

    Logind {
        standDown: hypridle.running
    }

    // hypridle doesn't touch the lid or the battery, so these run either way.
    Lid {}
    BatteryRules {}
}
