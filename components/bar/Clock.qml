import QtQuick
import Quickshell
import qs.core
import qs.services

// The time. With the phone installed, a click opens it. While the screen is
// being recorded, a red timer sits in front of it (click to stop).
Row {
    spacing: Theme.spacing

    RecordingChip {
        anchors.verticalCenter: parent.verticalCenter
    }

    Label {
        anchors.verticalCenter: parent.verticalCenter
        // 24-hour or 12-hour, with seconds when asked for.
        readonly property string format: Settings.clock24h
            ? (Settings.clockSeconds ? "HH:mm:ss" : "HH:mm")
            : (Settings.clockSeconds ? "h:mm:ss AP" : "h:mm AP")

        text: Qt.formatTime(clock.date, format)
        // The mode's lettering (Spider-Man: comic; Normal: Inter DemiBold).
        font.family: Theme.titleFont
        font.weight: Theme.titleWeight
        font.pixelSize: Math.round(13 * Theme.titleScale)

        MouseArea {
            anchors.fill: parent
            enabled: Registry.components.indexOf("phone") !== -1
            cursorShape: Qt.PointingHandCursor
            onClicked: PhonePanel.toggle()
        }
    }

    // Ticks once a minute unless seconds are showing.
    SystemClock {
        id: clock
        precision: Settings.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
