import QtQuick
import qs.core
import qs.services
import "../../services/lib/power.js" as P

// Power: when the computer locks and sleeps, what the lid and a low battery
// do (idle component), the power screen's hold time (power component), and
// the commands they run. Shown when either is installed; each part only with
// the component that reads it.
Page {
    id: root

    title: "Power"

    readonly property bool hasIdle: Registry.components.includes("idle")
    readonly property bool hasPower: Registry.components.includes("power")
    readonly property bool hasBattery: Battery.present && hasIdle
    readonly property var sleepActions: [{ id: "suspend", name: "Suspend" }, { id: "hibernate", name: "Hibernate" }]

    component Help: Text {
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    component Minutes: NumberRow {
        from: 0
        to: 120
        step: 1
        suffix: " min"
    }

    component Percent: NumberRow {
        visible: root.hasBattery
        from: 0
        to: 100
        step: 1
        suffix: " %"
    }

    // Only shown with the component that reads it.
    component Group: Column {
        width: parent?.width ?? 0
        spacing: 2
    }

    // A command that ends the session; empty means the default.
    component EndCommand: TextRow {
        required property string action
        text: Settings[action + "Command"]
        placeholder: P.DEFAULT_COMMANDS[action]
        onCommitted: t => Settings[action + "Command"] = t
    }

    // "Reset to default" under a command field.
    component ResetLink: Text {
        signal clicked
        text: "Reset to default"
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.underline: true
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: parent.clicked()
        }
    }

    Group {
        visible: root.hasIdle

        Section {
            title: "When idle"
        }
        Help {
            text: "Minutes without input. 0 = never."
        }
        Minutes {
            label: "Lock (plugged in)"
            value: Settings.idleAcLock
            onEdited: v => Settings.idleAcLock = v
        }
        Minutes {
            label: "Lock (on battery)"
            value: Settings.idleBatteryLock
            onEdited: v => Settings.idleBatteryLock = v
        }
        Minutes {
            label: "Screens off (on battery)"
            value: Settings.idleBatteryScreenOff
            onEdited: v => Settings.idleBatteryScreenOff = v
        }
        Minutes {
            label: "Sleep (on battery)"
            value: Settings.idleBatterySleep
            onEdited: v => Settings.idleBatterySleep = v
        }
        ChoiceRow {
            label: "Idle sleep action"
            model: root.sleepActions
            current: Settings.idleSleepAction
            onPicked: id => Settings.idleSleepAction = id
        }
        ChoiceRow {
            label: "Closing the lid"
            model: root.sleepActions
            current: Settings.lidAction
            onPicked: id => Settings.lidAction = id
        }

        Section {
            title: "Smart stay-awake"
        }
        SwitchRow {
            label: "While a window is fullscreen"
            checked: Settings.smartCaffeineFullscreen
            onToggled: on => Settings.smartCaffeineFullscreen = on
        }
        SwitchRow {
            label: "While media is playing"
            checked: Settings.smartCaffeineMedia
            onToggled: on => Settings.smartCaffeineMedia = on
        }
    }

    Section {
        visible: root.hasBattery
        title: "Battery"
    }
    Help {
        visible: root.hasBattery
        text: "Percent charge, while discharging. 0 = never."
    }
    Percent {
        label: "Power saver below"
        value: Settings.batteryPowerSaverBelow
        onEdited: v => Settings.batteryPowerSaverBelow = v
    }
    Percent {
        label: "Low warning at"
        value: Settings.batteryLow
        onEdited: v => Settings.batteryLow = v
    }
    Percent {
        label: "Critical at"
        value: Settings.batteryCritical
        onEdited: v => Settings.batteryCritical = v
    }
    ChoiceRow {
        visible: root.hasBattery
        label: "Critical action"
        model: [{ id: "hibernate", name: "Hibernate" }, { id: "suspend", name: "Suspend" }, { id: "none", name: "None" }]
        current: Settings.batteryCriticalAction
        onPicked: id => Settings.batteryCriticalAction = id
    }

    Group {
        visible: root.hasPower

        Section {
            title: "Power screen"
        }
        Help {
            text: "How long an option is held before it runs."
        }
        NumberRow {
            label: "Hold for"
            from: 0.2
            to: 5
            step: 0.1
            suffix: " s"
            value: Settings.powerHold
            onEdited: v => Settings.powerHold = v
        }
    }

    Section {
        title: "Commands"
    }
    TextRow {
        label: "Suspend"
        text: Settings.suspendCommand
        placeholder: "systemctl suspend"
        onCommitted: t => Settings.suspendCommand = t
    }
    ResetLink {
        onClicked: Settings.suspendCommand = "systemctl suspend"
    }
    TextRow {
        label: "Hibernate"
        text: Settings.hibernateCommand
        placeholder: "systemctl hibernate"
        onCommitted: t => Settings.hibernateCommand = t
    }
    ResetLink {
        onClicked: Settings.hibernateCommand = "systemctl hibernate"
    }

    Group {
        visible: root.hasPower

        EndCommand {
            label: "Shut down"
            action: "shutdown"
        }
        ResetLink {
            onClicked: Settings.shutdownCommand = ""
        }
        EndCommand {
            label: "Reboot"
            action: "reboot"
        }
        ResetLink {
            onClicked: Settings.rebootCommand = ""
        }
        EndCommand {
            label: "Log out"
            action: "logout"
        }
        ResetLink {
            onClicked: Settings.logoutCommand = ""
        }
    }
}
