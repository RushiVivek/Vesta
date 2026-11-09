import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/media.js" as M

// Pomodoro: work, then a short break, and a long break after every few work
// blocks. A notification and a chime mark each switch. The lengths can be
// changed below (kept with the alarms).
Item {
    id: root

    readonly property string phase: Alarms.pomoPhase
    readonly property real remaining: Math.max(0, Alarms.pomoEnd - Alarms.now)

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 24
        width: parent.width
        spacing: 6

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: ({ "": "Ready", work: "Focus", short: "Short break", long: "Long break" })[root.phase]
            color: Qt.rgba(1, 1, 1, 0.75)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(16)
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: root.phase === "" ? M.clock(Alarms.pomodoro.work * 60) : M.clock(Math.ceil(root.remaining / 1000))
            color: "white"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(56)
            font.weight: Theme.titleWeight
            font.features: { "tnum": 1 }
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: root.phase !== ""
            text: Alarms.pomoDone + (Alarms.pomoDone === 1 ? " block done" : " blocks done")
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
        }

        Item {
            width: 1
            height: 12
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            PillButton {
                visible: root.phase !== ""
                glyph: 0xF04DB // stop
                text: "Stop"
                onClicked: Alarms.stopPomodoro()
            }
            PillButton {
                primary: true
                glyph: root.phase === "" ? 0xF040A : 0xF04AD // play : skip-next
                text: root.phase === "" ? "Start" : "Skip"
                onClicked: root.phase === "" ? Alarms.startPomodoro() : Alarms.skipPomodoro()
            }
        }
    }

    Column {
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 4

        Stepper {
            label: "Work"
            value: Alarms.pomodoro.work
            from: 5
            to: 120
            step: 5
            suffix: " min"
            onMoved: v => Alarms.setPomodoro({ work: v })
        }
        Stepper {
            label: "Short break"
            value: Alarms.pomodoro.short
            from: 1
            to: 30
            suffix: " min"
            onMoved: v => Alarms.setPomodoro({ short: v })
        }
        Stepper {
            label: "Long break"
            value: Alarms.pomodoro.long
            from: 5
            to: 60
            step: 5
            suffix: " min"
            onMoved: v => Alarms.setPomodoro({ long: v })
        }
        Stepper {
            label: "Long break after"
            value: Alarms.pomodoro.every
            from: 2
            to: 8
            suffix: " blocks"
            onMoved: v => Alarms.setPomodoro({ every: v })
        }
    }
}
