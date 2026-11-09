import QtQuick
import qs.core

// A number nudged with - and + (or ← and → once Tab reaches it), kept
// between `from` and `to`. The page writes the setting in onEdited.
Item {
    id: root

    property string label
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string suffix
    signal edited(real v)

    // Rounded to the step, so repeated 0.1 steps don't drift.
    function nudge(dir) {
        const n = Math.round((value + dir * step) / step) * step;
        const v = Math.min(to, Math.max(from, Number(n.toFixed(6))));
        if (v !== value)
            edited(v);
    }

    width: parent?.width ?? 0
    implicitHeight: 40
    activeFocusOnTab: true

    Keys.onLeftPressed: nudge(-1)
    Keys.onRightPressed: nudge(1)

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }

    FocusRing {
        on: root.activeFocus
        anchors.fill: buttons
    }

    Row {
        id: buttons
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        ModeFrame {
            role: "control"
            id: minusBox
            borderWidth: 0
            width: 28
            height: 28
            radius: Theme.radius - 3
            color: minus.containsMouse ? Theme.overlay : Theme.surface
            opacity: root.value > root.from ? 1 : 0.4
            Text {
                anchors.centerIn: parent
                text: "−"
                color: minusBox.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.capitalization: minusBox.capitalization
                font.weight: minusBox.strong ? Font.ExtraBold : Font.Normal
            }
            MouseArea {
                id: minus
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.nudge(-1)
            }
        }
        Text {
            width: 64
            height: 28
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: root.value + root.suffix
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
        }
        ModeFrame {
            role: "control"
            id: plusBox
            borderWidth: 0
            width: 28
            height: 28
            radius: Theme.radius - 3
            color: plus.containsMouse ? Theme.overlay : Theme.surface
            opacity: root.value < root.to ? 1 : 0.4
            Text {
                anchors.centerIn: parent
                text: "+"
                color: plusBox.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.capitalization: plusBox.capitalization
                font.weight: plusBox.strong ? Font.ExtraBold : Font.Normal
            }
            MouseArea {
                id: plus
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.nudge(1)
            }
        }
    }
}
