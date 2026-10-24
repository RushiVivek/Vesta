import QtQuick
import qs.core

// Bar: which edge it sits on, the clock, and which items show.
Page {
    id: root

    title: "Bar"

    // Hides or shows one item; always writes a new array so the setting saves.
    function setHidden(name, hidden) {
        const rest = Settings.barHidden.filter(n => n !== name);
        Settings.barHidden = hidden ? rest.concat([name]) : rest;
    }

    Section {
        title: "Position"
    }
    ChoiceRow {
        label: "Edge"
        model: [{ id: "top", name: "Top" }, { id: "bottom", name: "Bottom" }]
        current: Settings.barPosition
        onPicked: id => Settings.barPosition = id
    }

    Section {
        title: "Clock"
    }
    SwitchRow {
        label: "24-hour"
        checked: Settings.clock24h
        onToggled: on => Settings.clock24h = on
    }
    SwitchRow {
        label: "Show seconds"
        checked: Settings.clockSeconds
        onToggled: on => Settings.clockSeconds = on
    }

    Section {
        title: "Items"
    }
    SwitchRow {
        label: "Media"
        checked: Settings.barHidden.indexOf("media") < 0
        onToggled: on => root.setHidden("media", !on)
    }
    SwitchRow {
        label: "Tray"
        checked: Settings.barHidden.indexOf("tray") < 0
        onToggled: on => root.setHidden("tray", !on)
    }
    SwitchRow {
        label: "Notification bell"
        checked: Settings.barHidden.indexOf("bell") < 0
        onToggled: on => root.setHidden("bell", !on)
    }
    SwitchRow {
        label: "Indicators"
        checked: Settings.barHidden.indexOf("indicators") < 0
        onToggled: on => root.setHidden("indicators", !on)
    }
}
