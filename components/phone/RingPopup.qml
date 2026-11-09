import QtQuick
import qs.core
import qs.services
import "common"

// What's ringing (alarms, the timer), over whatever the phone shows, with
// Stop and Snooze. Enter stops the newest one.
Column {
    id: root

    spacing: 8
    visible: Alarms.ringing.length > 0

    function stopNewest(): bool {
        const r = Alarms.ringing;
        if (r.length === 0)
            return false;
        Alarms.stop(r[r.length - 1].key);
        return true;
    }

    Repeater {
        model: Alarms.ringing

        // On the mode's caption box (Normal: a dark card with a pulsing
        // accent edge). Level, not tilted: it holds buttons.
        ModeFrame {
            id: ring
            required property var modelData
            role: "caption"
            urgent: true
            width: root.width
            height: 76
            radius: 20
            color: Qt.rgba(0.06, 0.06, 0.08, 0.92)
            borderWidth: 2
            borderColor: Theme.accent
            textColor: "white"

            // The edge pulses so it reads as ringing.
            SequentialAnimation on borderWidth {
                loops: Animation.Infinite
                running: root.visible
                NumberAnimation { to: 4; duration: 600; easing.type: Easing.InOutQuad }
                NumberAnimation { to: 2; duration: 600; easing.type: Easing.InOutQuad }
            }

            Text {
                id: bell
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                text: String.fromCodePoint(modelData.kind === "timer" ? 0xF051F : 0xF0020) // timer-sand : alarm
                color: ring.emphasis
                font.family: Theme.iconFont
                font.pixelSize: 26
            }
            Text {
                anchors.left: bell.right
                anchors.leftMargin: 12
                anchors.right: buttons.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.label
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: ring.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(16)
                font.weight: ring.strong ? Font.ExtraBold : Font.DemiBold
            }
            Row {
                id: buttons
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                PillButton {
                    visible: modelData.snoozable
                    text: "Snooze"
                    onClicked: Alarms.snooze(modelData.key)
                }
                PillButton {
                    primary: true
                    text: "Stop"
                    onClicked: Alarms.stop(modelData.key)
                }
            }
        }
    }
}
