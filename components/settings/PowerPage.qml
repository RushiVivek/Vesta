import QtQuick
import qs.core
import qs.services

// Power: when the computer locks and sleeps, what the lid and a low battery
// do, and the commands that suspend and hibernate.
Page {
    id: root

    title: "Power"

    readonly property bool hasIdle: Registry.components.includes("idle")
    readonly property bool hasBattery: hasIdle && Battery.present
    readonly property var sleepActions: [{ id: "suspend", name: "Suspend" }, { id: "hibernate", name: "Hibernate" }]

    component Help: Text {
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    component Minutes: NumberRow {
        visible: root.hasIdle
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

    Section {
        visible: root.hasIdle
        title: "When idle"
    }
    Help {
        visible: root.hasIdle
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
        visible: root.hasIdle
        label: "Idle sleep action"
        model: root.sleepActions
        current: Settings.idleSleepAction
        onPicked: id => Settings.idleSleepAction = id
    }
    ChoiceRow {
        visible: root.hasIdle
        label: "Closing the lid"
        model: root.sleepActions
        current: Settings.lidAction
        onPicked: id => Settings.lidAction = id
    }

    Section {
        visible: root.hasIdle
        title: "Smart stay-awake"
    }
    SwitchRow {
        visible: root.hasIdle
        label: "While a window is fullscreen"
        checked: Settings.smartCaffeineFullscreen
        onToggled: on => Settings.smartCaffeineFullscreen = on
    }
    SwitchRow {
        visible: root.hasIdle
        label: "While media is playing"
        checked: Settings.smartCaffeineMedia
        onToggled: on => Settings.smartCaffeineMedia = on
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
}
