import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/ics.js" as I

// The Calendar app: a month, with a dot under days that have events, and
// the picked day's events below. Tap an event to change it, + to add one.
//
// Keys: ←/→ a day, ↑/↓ a week, Page Up/Down a month, T today, N a new
// event, Enter opens the day's first event; in the form Ctrl+S saves.
Item {
    id: root

    readonly property date sel: Calendar.selected
    readonly property int firstDow: Qt.locale().firstDayOfWeek
    readonly property var grid: I.monthGrid(sel.getFullYear(), sel.getMonth(), firstDow)
    readonly property var dayEvents: I.onDay(Calendar.events, sel)
    readonly property bool editing: PhonePanel.sub === "event" && Calendar.draft !== null

    function sameDay(a: date, b: date): bool {
        return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate();
    }

    function moveDays(n: int) {
        Calendar.selected = new Date(sel.getFullYear(), sel.getMonth(), sel.getDate() + n);
    }

    // The same day in another month (the 31st becomes the month's last).
    function moveMonths(n: int) {
        const y = sel.getFullYear(), m = sel.getMonth() + n;
        const last = new Date(y, m + 1, 0).getDate();
        Calendar.selected = new Date(y, m, Math.min(sel.getDate(), last));
    }

    function add() {
        Calendar.draft = Calendar.newDraft(sel);
        PhonePanel.enter("event");
    }

    function edit(ev: var) {
        Calendar.draft = Calendar.editDraft(ev);
        PhonePanel.enter("event");
    }

    readonly property string keyHints: editing ? "Ctrl+S save · Esc cancel"
        : "N new · ←→ day · ↑↓ week · PgUp/PgDn month · T today · Enter open"

    function handleKey(event: var): bool {
        if (editing) {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_S) {
                form.item?.save();
                return true;
            }
            return false;
        }
        switch (event.key) {
        case Qt.Key_Left: moveDays(-1); return true;
        case Qt.Key_Right: moveDays(1); return true;
        case Qt.Key_Up: moveDays(-7); return true;
        case Qt.Key_Down: moveDays(7); return true;
        case Qt.Key_PageUp: moveMonths(-1); return true;
        case Qt.Key_PageDown: moveMonths(1); return true;
        case Qt.Key_T: Calendar.selected = new Date(); return true;
        case Qt.Key_N: add(); return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
            if (dayEvents.length > 0)
                edit(dayEvents[0]);
            return true;
        }
        return false;
    }

    // Leaving the form any way (back, Esc, home) drops the draft.
    Connections {
        target: PhonePanel
        function onSubChanged() {
            if (PhonePanel.sub !== "event")
                Calendar.draft = null;
        }
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16
        visible: !root.editing

        Row {
            id: header
            width: parent.width
            height: 40

            PillButton {
                glyph: 0xF0141 // chevron-left
                onClicked: root.moveMonths(-1)
            }
            Text {
                width: parent.width - 2 * 40
                height: parent.height
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: Qt.formatDate(root.sel, "MMMM yyyy")
                color: "white"
                font.family: Theme.titleFont
                font.pixelSize: Theme.title(18)
                font.weight: Theme.titleWeight

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Calendar.selected = new Date()
                }
            }
            PillButton {
                glyph: 0xF0142 // chevron-right
                onClicked: root.moveMonths(1)
            }
        }

        Grid {
            id: month
            anchors.top: header.bottom
            anchors.topMargin: 8
            width: parent.width
            columns: 7

            Repeater {
                model: 7

                Text {
                    required property int index
                    width: month.width / 7
                    height: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: Qt.locale().dayName((root.firstDow + index) % 7, Locale.NarrowFormat)
                    color: Qt.rgba(1, 1, 1, 0.55)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(12)
                }
            }
            Repeater {
                model: root.grid

                Item {
                    id: cell
                    required property date modelData
                    readonly property bool inMonth: modelData.getMonth() === root.sel.getMonth()
                    readonly property bool picked: root.sameDay(modelData, root.sel)
                    readonly property bool today: root.sameDay(modelData, new Date())
                    readonly property bool busy: I.onDay(Calendar.events, modelData).length > 0
                    width: month.width / 7
                    height: 44

                    Rectangle {
                        anchors.centerIn: parent
                        width: 36
                        height: 36
                        radius: 18
                        color: cell.picked ? Theme.accent : "transparent"
                        border.width: cell.today && !cell.picked ? 1 : 0
                        border.color: Theme.accent
                    }
                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.getDate()
                        color: cell.picked ? Theme.onAccent : "white"
                        opacity: cell.inMonth ? 1 : 0.35
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(14)
                        font.features: { "tnum": 1 }
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        visible: cell.busy
                        width: 5
                        height: 5
                        radius: 2.5
                        color: cell.picked ? "white" : Theme.accent
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Calendar.selected = cell.modelData
                    }
                }
            }
        }

        Text {
            id: dayTitle
            anchors.top: month.bottom
            anchors.topMargin: 12
            text: Qt.formatDate(root.sel, "dddd, d MMMM")
            color: Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            font.weight: Font.DemiBold
        }

        Text {
            anchors.top: dayTitle.bottom
            anchors.topMargin: 24
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.dayEvents.length === 0
            text: "Nothing on this day"
            color: Qt.rgba(1, 1, 1, 0.5)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
        }

        ListView {
            anchors.top: dayTitle.bottom
            anchors.topMargin: 8
            anchors.bottom: addButton.top
            anchors.bottomMargin: 8
            width: parent.width
            clip: true
            spacing: 6
            model: root.dayEvents

            delegate: Rectangle {
                required property var modelData
                width: ListView.view.width
                height: 52
                radius: 14
                color: tap.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.1)

                Rectangle {
                    x: 10
                    width: 4
                    height: parent.height - 20
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 2
                    color: Theme.accent
                }
                Column {
                    anchors.left: parent.left
                    anchors.leftMargin: 24
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Text {
                        width: parent.width
                        text: modelData.summary !== "" ? modelData.summary : "(No title)"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: "white"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(14)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: modelData.allDay ? "All day"
                            : Alarms.timeText(modelData.start.getHours(), modelData.start.getMinutes()) + " – " + Alarms.timeText(modelData.end.getHours(), modelData.end.getMinutes())
                        color: Qt.rgba(1, 1, 1, 0.65)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(12)
                    }
                }
                MouseArea {
                    id: tap
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.edit(modelData)
                }
            }
        }

        PillButton {
            id: addButton
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            primary: true
            glyph: 0xF0415 // plus
            text: "Event"
            onClicked: root.add()
        }
    }

    Loader {
        id: form
        anchors.fill: parent
        anchors.margins: 16
        active: root.editing
        sourceComponent: EventForm {}
    }
}
