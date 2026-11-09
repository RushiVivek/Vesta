import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/media.js" as M

// One countdown: a ring that empties as it runs, quick picks for 1, 5, 10
// and 15 minutes, or type a number of minutes.
Item {
    id: root

    readonly property real remaining: Alarms.timerRemaining()
    readonly property real fraction: Alarms.timerTotal > 0 ? remaining / Alarms.timerTotal : 0

    function focusMinutes() {
        custom.focusIn();
    }

    function startMinutes(m: real) {
        if (m > 0)
            Alarms.startTimer(Math.round(m * 60000));
    }

    Canvas {
        id: ring
        width: Math.min(parent.width, 240)
        height: width
        anchors.horizontalCenter: parent.horizontalCenter
        y: 16

        property real fraction: root.fraction
        onFractionChanged: requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            const r = width / 2 - 8;
            ctx.reset();
            ctx.lineWidth = 8;
            ctx.lineCap = "round";
            ctx.strokeStyle = Qt.rgba(1, 1, 1, 0.15);
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, 0, 2 * Math.PI);
            ctx.stroke();
            if (fraction > 0) {
                ctx.strokeStyle = Theme.accent;
                ctx.beginPath();
                ctx.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * fraction);
                ctx.stroke();
            }
        }

        Text {
            anchors.centerIn: parent
            text: Alarms.timerState === "idle" ? "0:00" : M.clock(Math.ceil(root.remaining / 1000))
            color: "white"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(48)
            font.weight: Theme.titleWeight
            font.features: { "tnum": 1 }
        }
    }

    Column {
        anchors.top: ring.bottom
        anchors.topMargin: 24
        width: parent.width
        spacing: 14

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            Repeater {
                model: [1, 5, 10, 15]

                PillButton {
                    required property int modelData
                    text: modelData + " min"
                    onClicked: root.startMinutes(modelData)
                }
            }
        }

        Field {
            id: custom
            placeholder: "Minutes"
            input.validator: DoubleValidator {
                bottom: 0
                top: 6000
            }
            onAccepted: t => {
                root.startMinutes(Number(t.replace(",", ".")));
                custom.text = "";
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8

            PillButton {
                visible: Alarms.timerState !== "idle"
                text: "Reset"
                onClicked: Alarms.resetTimer()
            }
            PillButton {
                visible: Alarms.timerState !== "idle"
                primary: true
                glyph: Alarms.timerState === "running" ? 0xF03E4 : 0xF040A // pause : play
                text: Alarms.timerState === "running" ? "Pause" : "Resume"
                onClicked: Alarms.timerState === "running" ? Alarms.pauseTimer() : Alarms.resumeTimer()
            }
        }
    }
}
