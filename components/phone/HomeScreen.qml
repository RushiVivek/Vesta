import QtQuick
import Quickshell
import qs.core
import qs.services

// The home screen: a big clock and the date, what's playing (only while
// something is), then the apps.
Item {
    id: root

    // { id, name, glyph, tint } for each app to show, in order.
    property var apps: []
    // Kept clear for the phone's top row (its 18 px margin and 32 px buttons).
    property real topInset: 18 + 32

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.fill: parent
        anchors.topMargin: root.topInset + 24
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 24

        Column {
            width: parent.width
            spacing: 4

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatTime(clock.date, Settings.clock24h ? "HH:mm" : "h:mm")
                color: "white"
                font.family: Theme.fontFamily
                font.pixelSize: 72
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(clock.date, "dddd, d MMMM")
                color: Qt.rgba(1, 1, 1, 0.8)
                font.family: Theme.fontFamily
                font.pixelSize: 15
            }
        }

        NowPlayingStrip {
            width: parent.width
            visible: Media.title !== ""
        }

        Grid {
            width: parent.width
            columns: 4
            columnSpacing: (width - 4 * 64) / 3
            rowSpacing: 20

            Repeater {
                model: root.apps

                AppIcon {
                    required property var modelData
                    name: modelData.name
                    glyph: modelData.glyph
                    tint: modelData.tint
                    onClicked: PhonePanel.goTo(modelData.id)
                }
            }
        }
    }
}
