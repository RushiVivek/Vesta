import QtQuick
import qs.core
import qs.services
import "../../services/lib/capture.js" as Ca

// While the screen is being recorded: a red pill with how long it's been
// going. Click to stop. Takes no room otherwise.
Rectangle {
    id: root

    visible: Recorder.recording
    width: visible ? row.implicitWidth + 16 : 0
    height: 20
    radius: Theme.corner(height / 2)
    color: BarColors.alert

    property real now: Date.now()

    Timer {
        running: Recorder.recording
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            text: "●"
            color: "white"
            font.pixelSize: 10
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: Ca.elapsed(root.now - Recorder.startedAt)
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.weight: Font.DemiBold
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Recorder.stop()
    }
}
