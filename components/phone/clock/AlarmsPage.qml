import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/clock.js" as C

// The alarms, earliest time first: tap one to change it, flip its switch to
// turn it on or off, + to add one.
Item {
    id: root

    readonly property var sorted: Alarms.alarms.slice().sort((a, b) => (a.hour * 60 + a.minute) - (b.hour * 60 + b.minute))
    // The alarm picked with ↑↓, and the one Delete was pressed on once.
    property int pick: 0
    property string confirmId: ""

    function handleKey(event: var): bool {
        const k = event.key;
        const a = sorted[Math.min(pick, sorted.length - 1)];
        if (k !== Qt.Key_Delete)
            confirmId = "";
        if (k === Qt.Key_N) {
            PhonePanel.enter("alarm:new");
        } else if (k === Qt.Key_Down || k === Qt.Key_Up) {
            pick = Math.max(0, Math.min(sorted.length - 1, pick + (k === Qt.Key_Down ? 1 : -1)));
            list.positionViewAtIndex(pick, ListView.Contain);
        } else if ((k === Qt.Key_Return || k === Qt.Key_Enter) && a) {
            PhonePanel.enter("alarm:" + a.id);
        } else if (k === Qt.Key_Space && a) {
            Alarms.update(a.id, { on: !a.on });
        } else if (k === Qt.Key_Delete && a) {
            if (confirmId === a.id) {
                Alarms.remove(a.id);
                confirmId = "";
                pick = Math.max(0, pick - 1);
            } else {
                confirmId = a.id;
            }
        } else {
            return false;
        }
        return true;
    }

    Text {
        anchors.centerIn: parent
        visible: root.sorted.length === 0
        text: "No alarms"
        color: Qt.rgba(1, 1, 1, 0.6)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
    }

    ListView {
        id: list
        anchors.fill: parent
        anchors.bottomMargin: 56
        clip: true
        spacing: 8
        model: root.sorted

        delegate: Rectangle {
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 76
            radius: 18
            color: modelData.id === root.confirmId ? Theme.urgent : tap.containsMouse || index === root.pick ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.1)

            MouseArea {
                id: tap
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: PhonePanel.enter("alarm:" + modelData.id)
            }
            Column {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: toggle.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: modelData.on ? 1 : 0.5

                Text {
                    text: Alarms.timeText(modelData.hour, modelData.minute)
                    color: "white"
                    font.family: Theme.titleFont
                    font.pixelSize: Theme.title(28)
                    font.weight: Theme.titleWeight
                    font.features: { "tnum": 1 }
                }
                Text {
                    width: parent.width
                    text: modelData.id === root.confirmId ? "Press Delete again to remove"
                        : [modelData.label, C.daysLabel(modelData.days)].filter(s => s !== "").join(" · ") + (modelData.snoozeUntil > 0 ? " · snoozed" : "")
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(12)
                }
            }
            Switch {
                id: toggle
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                checked: modelData.on
                onToggled: on => Alarms.update(modelData.id, { on: on })
            }
        }
    }

    PillButton {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        primary: true
        glyph: 0xF0415 // plus
        text: "Alarm"
        onClicked: PhonePanel.enter("alarm:new")
    }
}
