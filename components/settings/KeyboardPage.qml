import QtQuick
import qs.core
import qs.services

// Keyboard & touchpad: Hyprland's input options, shown as Hyprland has them
// now. A change here overrides the hypr config (which stays untouched) until
// the config is edited again; the link at the bottom forgets every change.
Page {
    id: root

    title: "Keyboard & touchpad"

    component Help: Text {
        width: parent?.width ?? 0
        wrapMode: Text.WordWrap
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Help {
        text: "These change Hyprland's settings on top of your hypr config, which is never edited. Changing a value in your config later wins again."
    }

    Section {
        title: "Keyboard"
    }
    ChoiceRow {
        label: "Layout"
        searchable: true
        model: [{ id: "", name: "Default (us)" }].concat(Input.layouts)
        current: Input.kbLayout
        onPicked: id => Input.set("kbLayout", id)
    }
    NumberRow {
        label: "Repeat rate"
        value: Input.repeatRate
        from: 10
        to: 80
        step: 5
        suffix: " /s"
        onEdited: v => Input.set("repeatRate", v)
    }
    NumberRow {
        label: "Repeat delay"
        value: Input.repeatDelay
        from: 150
        to: 1000
        step: 50
        suffix: " ms"
        onEdited: v => Input.set("repeatDelay", v)
    }

    Section {
        title: "Touchpad"
    }
    SwitchRow {
        label: "Natural scrolling"
        checked: Input.naturalScroll
        onToggled: on => Input.set("naturalScroll", on)
    }
    SwitchRow {
        label: "Tap to click"
        checked: Input.tapToClick
        onToggled: on => Input.set("tapToClick", on)
    }
    NumberRow {
        label: "Pointer speed"
        value: Input.sensitivity
        from: -1
        to: 1
        step: 0.1
        onEdited: v => Input.set("sensitivity", v)
    }

    Item {
        width: 1
        height: Theme.spacing
    }
    Text {
        text: "Reset to Hyprland config"
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.underline: true
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: Hypr.resetOverrides("input:")
        }
    }
}
