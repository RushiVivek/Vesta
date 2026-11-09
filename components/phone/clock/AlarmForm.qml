import QtQuick
import qs.core
import qs.services
import "../common"

// Adding or changing an alarm: its time, a label, the days it repeats on
// (none = once), how long a snooze lasts and how many it gets (Default =
// the Settings → Phone value). Save keeps it, Delete removes it; back / Esc drops changes.
Item {
    id: root

    // An alarm's id, or "new".
    property string alarmId
    readonly property var existing: Alarms.alarmById(alarmId)

    property int hour: existing?.hour ?? 7
    property int minute: existing?.minute ?? 0
    property var days: existing?.days ?? []
    property int snoozeMin: existing?.snoozeMin ?? 5
    property int snoozeLimit: existing?.snoozeLimit ?? -1

    function save() {
        const label = labelField.text.trim();
        if (existing)
            Alarms.update(existing.id, { hour: hour, minute: minute, label: label, days: days, on: true, snoozeMin: snoozeMin, snoozeLimit: snoozeLimit });
        else
            Alarms.add(hour, minute, label, days, snoozeMin, snoozeLimit);
        PhonePanel.back();
    }

    Component.onCompleted: labelField.text = existing?.label ?? ""

    Column {
        anchors.fill: parent
        spacing: 12

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Alarms.timeText(root.hour, root.minute)
            color: "white"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(44)
            font.weight: Theme.titleWeight
            font.features: { "tnum": 1 }
        }

        Stepper {
            label: "Hour"
            value: root.hour
            from: 0
            to: 23
            wrap: true
            text: Settings.clock24h ? String(root.hour).padStart(2, "0") : ((root.hour + 11) % 12 + 1) + (root.hour < 12 ? " AM" : " PM")
            onMoved: v => root.hour = v
        }
        Stepper {
            label: "Minute"
            value: root.minute
            from: 0
            to: 59
            wrap: true
            text: String(root.minute).padStart(2, "0")
            onMoved: v => root.minute = v
        }

        Field {
            id: labelField
            placeholder: "Label"
            onAccepted: root.save()
        }

        // Monday first; each a toggle.
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6

            Repeater {
                model: [1, 2, 3, 4, 5, 6, 0]

                Rectangle {
                    required property int modelData
                    readonly property bool on: root.days.indexOf(modelData) !== -1
                    width: 38
                    height: 38
                    radius: 19
                    color: on ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)

                    Text {
                        anchors.centerIn: parent
                        text: "SMTWTFS"[parent.modelData]
                        color: parent.on ? Theme.onAccent : "white"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(14)
                        font.weight: Font.DemiBold
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.days = parent.on ? root.days.filter(d => d !== parent.modelData) : root.days.concat([parent.modelData]).sort()
                    }
                }
            }
        }

        Text {
            text: "Snooze for"
            color: Qt.rgba(1, 1, 1, 0.65)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
        Chips {
            model: [{ id: 5, name: "5 min" }, { id: 10, name: "10 min" }, { id: 15, name: "15 min" }]
            current: root.snoozeMin
            onPicked: id => root.snoozeMin = id
        }
        Text {
            text: "Snoozes"
            color: Qt.rgba(1, 1, 1, 0.65)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
        Chips {
            model: [{ id: -1, name: "Default (" + (Settings.alarmSnoozeLimit === 0 ? "forever" : Settings.alarmSnoozeLimit) + ")" }, { id: 1, name: "1" }, { id: 3, name: "3" },
                { id: 5, name: "5" }, { id: 0, name: "Forever" }, { id: -2, name: "Off" }]
            current: root.snoozeLimit
            onPicked: id => root.snoozeLimit = id
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        PillButton {
            visible: root.existing !== null
            danger: true
            glyph: 0xF09E7 // delete-outline
            onClicked: {
                Alarms.remove(root.alarmId);
                PhonePanel.back();
            }
        }
        PillButton {
            text: "Cancel"
            onClicked: PhonePanel.back()
        }
        PillButton {
            primary: true
            text: "Save"
            onClicked: root.save()
        }
    }
}
