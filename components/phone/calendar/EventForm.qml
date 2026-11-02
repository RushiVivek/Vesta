import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/clock.js" as C

// Adding or changing an event: title, day, all day or a start and end time,
// and a reminder. Every change goes into Calendar.draft at once, so pinning
// the phone mid-edit keeps it. An end before the start can't be saved.
Item {
    id: root

    readonly property var d: Calendar.draft
    readonly property bool existing: d.path !== ""
    readonly property bool valid: d.allDay ? d.end > d.start : d.end >= d.start
    property bool confirmDelete: false

    readonly property var reminders: [
        { id: -1, name: "None" }, { id: 0, name: "At start" }, { id: 5, name: "5 min" }, { id: 15, name: "15 min" },
        { id: 30, name: "30 min" }, { id: 60, name: "1 hour" }, { id: 1440, name: "1 day" }
    ]

    function change(c: var) {
        Calendar.draft = Object.assign({}, Calendar.draft, c);
    }

    // Moves the whole event by days, keeping its times and length.
    function shiftDays(n: int) {
        const s = d.start, e = d.end;
        change({
            start: new Date(s.getFullYear(), s.getMonth(), s.getDate() + n, s.getHours(), s.getMinutes()),
            end: new Date(e.getFullYear(), e.getMonth(), e.getDate() + n, e.getHours(), e.getMinutes())
        });
    }

    function setAllDay(on: bool) {
        const s = d.start;
        if (on)
            change({ allDay: true, start: new Date(s.getFullYear(), s.getMonth(), s.getDate()), end: new Date(s.getFullYear(), s.getMonth(), s.getDate() + 1) });
        else
            change({ allDay: false, start: new Date(s.getFullYear(), s.getMonth(), s.getDate(), 9), end: new Date(s.getFullYear(), s.getMonth(), s.getDate(), 10) });
    }

    // A typed time for the start or end; the end follows a moved start so
    // the event keeps its length.
    function setTime(which: string, text: string): bool {
        const m = C.parseClock(text);
        if (m < 0)
            return false;
        const base = which === "start" ? d.start : d.end;
        const t = new Date(base.getFullYear(), base.getMonth(), base.getDate(), Math.floor(m / 60), m % 60);
        if (which === "start")
            change({ start: t, end: new Date(t.getTime() + (d.end - d.start)) });
        else
            change({ end: t < d.start ? new Date(d.start.getFullYear(), d.start.getMonth(), d.start.getDate(), Math.floor(m / 60), m % 60) : t });
        return true;
    }

    function timeOf(t: date): string {
        return Alarms.timeText(t.getHours(), t.getMinutes());
    }

    function save() {
        if (!valid)
            return;
        const title = titleField.text.trim();
        Calendar.save(Object.assign({}, d, { summary: title !== "" ? title : "(No title)" }));
        PhonePanel.back();
    }

    Component.onCompleted: {
        titleField.text = d.summary;
        if (!existing)
            titleField.focusIn();
    }

    Column {
        width: parent.width
        spacing: 14

        Field {
            id: titleField
            placeholder: "Title"
            onAccepted: root.save()
            input.onTextEdited: root.change({ summary: titleField.text })
        }

        Row {
            width: parent.width
            height: 40

            PillButton {
                glyph: 0xF0141 // chevron-left
                onClicked: root.shiftDays(-1)
            }
            Text {
                width: parent.width - 2 * 40
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Qt.formatDate(root.d.start, "ddd, d MMMM yyyy")
                color: "white"
                font.family: Theme.fontFamily
                font.pixelSize: 15
                font.weight: Font.DemiBold
            }
            PillButton {
                glyph: 0xF0142 // chevron-right
                onClicked: root.shiftDays(1)
            }
        }

        Item {
            width: parent.width
            height: 30

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "All day"
                color: "white"
                font.family: Theme.fontFamily
                font.pixelSize: 14
            }
            Switch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: root.d.allDay
                onToggled: on => root.setAllDay(on)
            }
        }

        Row {
            width: parent.width
            spacing: 8
            visible: !root.d.allDay

            Repeater {
                model: ["start", "end"]

                Column {
                    required property string modelData
                    width: (parent.width - 8) / 2
                    spacing: 4

                    Text {
                        text: modelData === "start" ? "Starts" : "Ends"
                        color: Qt.rgba(1, 1, 1, 0.65)
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                    Field {
                        id: timeField
                        width: parent.width
                        border.width: !root.valid && modelData === "end" ? 1 : (input.activeFocus ? 1 : 0)
                        border.color: !root.valid && modelData === "end" ? Theme.urgent : Theme.accent
                        text: root.timeOf(modelData === "start" ? root.d.start : root.d.end)
                        // A time that doesn't read goes back to the saved one.
                        input.onEditingFinished: {
                            if (!root.setTime(modelData, timeField.text))
                                timeField.text = root.timeOf(modelData === "start" ? root.d.start : root.d.end);
                        }
                    }
                }
            }
        }

        Text {
            text: "Reminder"
            color: Qt.rgba(1, 1, 1, 0.65)
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        Flow {
            width: parent.width
            spacing: 6

            Repeater {
                model: root.reminders

                Rectangle {
                    required property var modelData
                    readonly property bool on: root.d.reminder === modelData.id
                    width: label.implicitWidth + 22
                    height: 30
                    radius: 15
                    color: on ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)

                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: parent.modelData.name
                        color: parent.on ? Theme.onAccent : "white"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.change({ reminder: parent.modelData.id })
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: root.d.recurring
            wrapMode: Text.Wrap
            text: "Repeats — shown on its first date only"
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        PillButton {
            visible: root.existing
            danger: true
            glyph: 0xF09E7 // delete-outline
            text: root.confirmDelete ? "Delete?" : ""
            onClicked: {
                if (!root.confirmDelete) {
                    root.confirmDelete = true;
                    return;
                }
                Calendar.remove(root.d);
                PhonePanel.back();
            }
        }
        PillButton {
            text: "Cancel"
            onClicked: PhonePanel.back()
        }
        PillButton {
            primary: true
            enabled: root.valid
            text: "Save"
            onClicked: root.save()
        }
    }
}
