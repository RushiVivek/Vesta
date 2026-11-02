import QtQuick
import qs.core
import qs.services
import "../common"

// Adding or changing an alarm: its time, a label, the days it repeats on
// (none = once). Save keeps it, Delete removes it; back / Esc drops changes.
Item {
    id: root

    // An alarm's id, or "new".
    property string alarmId
    readonly property var existing: Alarms.alarmById(alarmId)

    property int hour: existing?.hour ?? 7
    property int minute: existing?.minute ?? 0
    property var days: existing?.days ?? []

    function save() {
        const label = labelField.text.trim();
        if (existing)
            Alarms.update(existing.id, { hour: hour, minute: minute, label: label, days: days, on: true });
        else
            Alarms.add(hour, minute, label, days);
        PhonePanel.back();
    }

    Component.onCompleted: labelField.text = existing?.label ?? ""

    Column {
        anchors.fill: parent
        spacing: 18

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Alarms.timeText(root.hour, root.minute)
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: 56
            font.weight: Font.DemiBold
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
                        font.pixelSize: 14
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
