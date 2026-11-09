import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/clock.js" as C

// A stopwatch with laps (newest on top: the lap's own time, then the total).
Item {
    id: root

    readonly property bool running: Alarms.swStart > 0
    readonly property real elapsed: Alarms.swElapsed()

    Text {
        id: big
        anchors.horizontalCenter: parent.horizontalCenter
        y: 40
        text: C.stopwatch(root.elapsed)
        color: "white"
        font.family: Theme.titleFont
        font.pixelSize: Theme.title(52)
        font.weight: Theme.titleWeight
        font.features: { "tnum": 1 }
    }

    Row {
        id: buttons
        anchors.top: big.bottom
        anchors.topMargin: 24
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8

        PillButton {
            visible: root.running || root.elapsed > 0
            glyph: root.running ? 0xF023D : 0 // flag-outline
            text: root.running ? "Lap" : "Reset"
            onClicked: root.running ? Alarms.lap() : Alarms.resetStopwatch()
        }
        PillButton {
            primary: true
            glyph: root.running ? 0xF03E4 : 0xF040A // pause : play
            text: root.running ? "Pause" : root.elapsed > 0 ? "Resume" : "Start"
            onClicked: root.running ? Alarms.pauseStopwatch() : Alarms.startStopwatch()
        }
    }

    ListView {
        anchors.top: buttons.bottom
        anchors.topMargin: 20
        anchors.bottom: parent.bottom
        width: parent.width
        clip: true
        model: Alarms.laps

        delegate: Item {
            required property real modelData
            required property int index
            readonly property int number: Alarms.laps.length - index
            readonly property real split: modelData - (Alarms.laps[index + 1] ?? 0)
            width: ListView.view.width
            height: 36

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Lap " + parent.number
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                text: C.stopwatch(parent.split)
                color: "white"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.features: { "tnum": 1 }
            }
            Text {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: C.stopwatch(parent.modelData)
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.features: { "tnum": 1 }
            }
        }
    }
}
