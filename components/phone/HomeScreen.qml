import QtQuick
import Quickshell
import qs.core
import qs.services
import "weather"
import "../../services/lib/phone.js" as P

// The home screen: a big clock, the date and the weather, what's playing (only while
// something is), then the apps.
Item {
    id: root

    // { id, name, glyph, tint } for each app to show, in order.
    property var apps: []
    // Extra room kept clear at the top.
    property real topInset: 0

    // The number keys open apps (1 the first … 0 the tenth); each icon
    // shows its number while the phone has the keyboard.
    readonly property bool keyed: PhonePanel.centre || PhonePanel.focused
    readonly property string keyHints: "1–9, 0 open an app"

    function handleKey(event: var): bool {
        const app = P.appForKey(apps.map(a => a.id), event.text);
        if (app === "")
            return false;
        PhonePanel.goTo(app);
        return true;
    }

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
                font.pixelSize: Theme.body(72)
                font.weight: Font.DemiBold
            }
            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDate(clock.date, "dddd, d MMMM")
                color: Qt.rgba(1, 1, 1, 0.8)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(15)
            }
            // The weather, once a city is set and it has a reading.
            Loader {
                anchors.horizontalCenter: parent.horizontalCenter
                active: Weather.set
                visible: Weather.data !== null
                sourceComponent: WeatherGlance {}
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
                    required property int index
                    badge: root.keyed && index < 10 ? String((index + 1) % 10) : ""
                    name: modelData.name
                    glyph: modelData.glyph
                    tint: modelData.tint
                    onClicked: PhonePanel.goTo(modelData.id)
                }
            }
        }
    }
}
