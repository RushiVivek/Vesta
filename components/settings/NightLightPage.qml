import QtQuick
import qs.core
import qs.services

// Night light: on/off, how warm, and an optional schedule. Without
// hyprsunset there is nothing to set, so the page says what to install.
Page {
    id: root

    title: "Night light"

    Text {
        visible: !NightLight.available
        text: "Install hyprsunset to use night light."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    Section {
        visible: NightLight.available
        title: "Screen"
    }
    SwitchRow {
        visible: NightLight.available
        label: "Night light"
        checked: Settings.nightLight
        onToggled: on => Settings.nightLight = on
    }
    NumberRow {
        visible: NightLight.available
        label: "Temperature"
        value: Settings.nightLightTemp
        from: 2500
        to: 6500
        step: 100
        suffix: " K"
        onEdited: v => Settings.nightLightTemp = v
    }

    Section {
        visible: NightLight.available
        title: "Schedule"
    }
    SwitchRow {
        visible: NightLight.available
        label: "Schedule"
        checked: Settings.nightLightSchedule
        onToggled: on => Settings.nightLightSchedule = on
    }
    TimeRow {
        visible: NightLight.available
        label: "From"
        time: Settings.nightLightFrom
        onCommitted: t => Settings.nightLightFrom = t
    }
    TimeRow {
        visible: NightLight.available
        label: "To"
        time: Settings.nightLightTo
        onCommitted: t => Settings.nightLightTo = t
    }
}
