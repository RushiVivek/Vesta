import QtQuick
import qs.core
import qs.services
import "../../services/lib/displays.js" as D

// Displays: where the monitors sit, then a card per monitor (mode, scale,
// on/off), shown as Hyprland has them now. Every change is tried with a 15 s
// "Keep these settings?" countdown (ConfirmDisplays) and only kept ones are
// saved, as overrides of the hypr config (which stays untouched).
Page {
    id: root

    title: "Displays"

    readonly property var scales: [1, 1.25, 1.5, 1.75, 2]
    // Nothing can change while a change waits for Keep.
    readonly property bool locked: Displays.confirming || Displays.busy

    component Help: Text {
        width: parent?.width ?? 0
        wrapMode: Text.WordWrap
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }

    Help {
        text: "Each change is tried for 15 seconds: keep it, or it goes back by itself. Kept changes apply on top of your hypr config, which is never edited; changing a monitor's mode, scale or on/off there later wins again."
    }

    Section {
        title: "Arrangement"
    }
    Arrangement {}
    Help {
        visible: Displays.monitors.filter(m => m.state.enabled).length > 1
        text: "Drag a monitor; it snaps to the nearest edge of another."
    }

    Repeater {
        model: Displays.monitors

        Column {
            id: card

            required property var modelData
            readonly property var mon: modelData.state
            // Scale presets, plus the live one if Hyprland settled on another.
            readonly property var scaleModel: {
                const list = root.scales.slice();
                if (!list.some(s => Math.abs(s - mon.scale) < 0.001))
                    list.push(mon.scale);
                return list.map(s => ({ id: String(s), name: D.scaleLabel(s) }));
            }

            width: parent?.width ?? 0
            enabled: !root.locked
            opacity: enabled ? 1 : 0.6

            // The connector name as it is (a Section would upper-case it).
            Text {
                topPadding: 14
                text: card.modelData.name
                color: Theme.accent
                font.family: Theme.fontFamily
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }
            Help {
                text: card.modelData.description
            }
            ChoiceRow {
                visible: card.mon.enabled
                label: "Mode"
                model: card.modelData.modes.map(m => ({ id: m, name: D.modeLabel(m) }))
                current: card.mon.mode
                onPicked: id => Displays.setMode(card.modelData.description, id)
            }
            ChoiceRow {
                visible: card.mon.enabled
                label: "Scale"
                model: card.scaleModel
                current: String(card.mon.scale)
                onPicked: id => Displays.setScale(card.modelData.description, Number(id))
            }
            SwitchRow {
                readonly property bool last: card.mon.enabled && Displays.lastEnabled(card.modelData.description)
                label: last ? "On (the only monitor on, so it stays on)" : "On"
                checked: card.mon.enabled
                onToggled: on => {
                    if (!last)
                        Displays.setEnabled(card.modelData.description, on);
                }
            }
        }
    }

    Item {
        width: 1
        height: Theme.spacing
    }
    Text {
        text: "Reset to Hyprland config"
        color: Theme.accent
        opacity: root.locked ? 0.6 : 1
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.underline: true
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: Displays.reset()
        }
    }
}
