import QtQuick
import qs.core

// Bar: which edge it sits on, the clock, and where each item sits.
Page {
    id: root

    title: "Bar"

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
        title: "Layout"
    }
    BarLayoutEditor {}
}
