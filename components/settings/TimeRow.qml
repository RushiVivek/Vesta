import QtQuick
import qs.core
import "../../services/lib/schedule.js" as Schedule

// A time of day as "HH:MM". Something that isn't a time is refused: the field
// goes back to the saved time. The page writes the setting in onCommitted.
Item {
    id: root

    property string label
    property string time: "00:00"
    signal committed(string t)

    width: parent?.width ?? 0
    implicitHeight: 40

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    Rectangle {
        id: box
        property bool bad: false
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: 70
        height: 28
        radius: Theme.radius - 3
        color: Theme.surface
        border.width: 1
        border.color: bad ? Theme.urgent : field.activeFocus ? Theme.accent : "transparent"

        TextInput {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            maximumLength: 5
            inputMethodHints: Qt.ImhPreferNumbers
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: 13
            Binding on text {
                value: root.time
                when: !field.activeFocus
            }
            onTextEdited: box.bad = false
            onEditingFinished: {
                if (Schedule.minutes(text) < 0) {
                    box.bad = true;
                    text = root.time;
                    // Shown for a moment, then back to normal.
                    badTimer.restart();
                } else if (text !== root.time) {
                    root.committed(text);
                }
            }
        }

        Timer {
            id: badTimer
            interval: 1200
            onTriggered: box.bad = false
        }
    }
}
