import QtQuick
import qs.core
import qs.services
import "../../services/lib/notifs.js" as N

// Notifications: where popups appear and for how long, when to stay quiet,
// and which apps never pop up (their notifications still go to history).
Page {
    id: root

    title: "Notifications"

    // Apps seen in history, plus muted ones that haven't been seen lately.
    readonly property var apps: Array.from(new Set(N.appsSeen(Notifs.history).concat(Settings.mutedApps))).sort()

    // Mutes or unmutes one app; always writes a new array so the setting saves.
    function setMuted(name, muted) {
        const rest = Settings.mutedApps.filter(n => n !== name);
        Settings.mutedApps = muted ? rest.concat([name]) : rest;
    }

    Section {
        title: "Popups"
    }
    ChoiceRow {
        label: "Position"
        model: [
            { id: "top-center", name: "Top center" },
            { id: "top-right", name: "Top right" },
            { id: "top-left", name: "Top left" },
            { id: "bottom-right", name: "Bottom right" },
            { id: "bottom-left", name: "Bottom left" }
        ]
        current: Settings.notifPosition
        onPicked: id => Settings.notifPosition = id
    }
    NumberRow {
        label: "Default timeout"
        value: Settings.notifTimeout
        from: 1
        to: 30
        step: 1
        suffix: " s"
        onEdited: v => Settings.notifTimeout = v
    }

    Section {
        title: "Do not disturb"
    }
    SwitchRow {
        label: "Schedule"
        checked: Settings.dndSchedule
        onToggled: on => Settings.dndSchedule = on
    }
    TimeRow {
        label: "From"
        time: Settings.dndFrom
        onCommitted: t => Settings.dndFrom = t
    }
    TimeRow {
        label: "To"
        time: Settings.dndTo
        onCommitted: t => Settings.dndTo = t
    }
    SwitchRow {
        label: "While a window is fullscreen"
        checked: Settings.dndFullscreen
        onToggled: on => Settings.dndFullscreen = on
    }

    Section {
        title: "Muted apps"
    }
    Text {
        visible: root.apps.length === 0
        text: "Apps that send notifications will be listed here."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }
    Repeater {
        model: root.apps
        SwitchRow {
            required property string modelData
            label: modelData
            checked: Settings.mutedApps.indexOf(modelData) !== -1
            onToggled: on => root.setMuted(modelData, on)
        }
    }
}
