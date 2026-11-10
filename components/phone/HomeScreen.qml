import QtQuick
import Quickshell
import qs.core
import qs.services
import "weather"
import "../../services/lib/phone.js" as P

// The home screen: a big clock, the date and the weather, what's playing (only while
// something is) at the top; the apps at the bottom.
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
    // The time as the bar shows it (12- or 24-hour).
    readonly property var face: P.clockFace(clock.hours, clock.minutes, Settings.clock24h)

    Column {
        anchors.fill: parent
        anchors.topMargin: root.topInset + 24
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        spacing: 24

        Column {
            width: parent.width
            spacing: 4

            // The time, in the mode's heading lettering, on the mode's
            // caption box (Normal: plain white text, no box).
            ModeFrame {
                id: timeBox
                role: "caption"
                anchors.horizontalCenter: parent.horizontalCenter
                // A mode's caption runs wide like a comic caption (most of
                // the screen); Normal's is just the text.
                readonly property real textWidth: time.implicitWidth + (meridiem.visible ? meridiem.implicitWidth + 4 : 0)
                width: Math.max(textWidth + 6 * padding, padding > 0 ? parent.width * 0.82 : 0) + inset
                height: time.implicitHeight + 2 * padding + inset
                rotation: tilt
                antialiasing: tilt !== 0
                borderWidth: 0
                color: "transparent"
                textColor: "white"

                // The frame's ink drop under the letters, if it wants one.
                Text {
                    x: time.x + 5
                    y: time.y + 5
                    visible: timeBox.letterShadow.a > 0
                    text: time.text
                    color: timeBox.letterShadow
                    font: time.font
                }
                Text {
                    id: time
                    // Centred in the box, clear of the plate or shadow.
                    x: (timeBox.width - timeBox.inset - timeBox.textWidth) / 2
                    y: timeBox.padding
                    text: root.face.time
                    color: timeBox.foreground
                    font.family: Theme.titleFont
                    font.pixelSize: Theme.title(72)
                    font.weight: Theme.titleWeight
                    font.letterSpacing: timeBox.letterSpacing
                }
                // A small AM / PM by a 12-hour time, if the mode wants it.
                Text {
                    id: meridiem
                    visible: root.face.ap !== "" && (Mode.style("phone")?.meridiem ?? false)
                    anchors.left: time.right
                    anchors.leftMargin: 4
                    anchors.baseline: time.baseline
                    text: root.face.ap
                    color: timeBox.foreground
                    font.family: Theme.titleFont
                    font.pixelSize: Theme.title(18)
                    font.weight: Theme.titleWeight
                }
            }

            // The date and the weather (once a city is set and it has a
            // reading), on one box of the mode's (Normal: none).
            ModeFrame {
                id: dateBox
                role: "tag"
                anchors.horizontalCenter: parent.horizontalCenter
                width: dateColumn.implicitWidth + 2 * padding
                height: dateColumn.implicitHeight + 2 * padding
                borderWidth: 0
                color: "transparent"
                textColor: "white"
                mutedColor: Qt.rgba(1, 1, 1, 0.8)

                // Under each other, or side by side (the mode's choice), each
                // centred.
                Grid {
                    id: dateColumn
                    readonly property var look: Mode.style("phone") ?? {}
                    x: dateBox.padding
                    y: dateBox.padding
                    columns: look.dateInline ? 2 : 1
                    rowSpacing: 4
                    columnSpacing: 12
                    horizontalItemAlignment: Grid.AlignHCenter
                    verticalItemAlignment: Grid.AlignVCenter

                    Text {
                        // Its own length, up to the screen's width.
                        width: Math.min(implicitWidth, dateBox.parent.width - 2 * dateBox.padding)
                        text: Qt.formatDate(clock.date, dateColumn.look.dateFormat ?? "dddd, d MMMM")
                        elide: Text.ElideRight
                        color: dateBox.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(15)
                        font.capitalization: dateBox.capitalization
                        font.weight: dateBox.strong ? Font.Bold : Font.Normal
                    }
                    Loader {
                        active: Weather.set
                        visible: Weather.data !== null
                        sourceComponent: WeatherGlance {
                            ink: dateBox.foreground
                            quiet: dateBox.muted
                            capitalization: dateBox.capitalization
                            strong: dateBox.strong
                        }
                    }
                }
            }
        }

        NowPlayingStrip {
            width: parent.width
            visible: Media.title !== ""
        }
    }

    // The apps sit at the bottom, within reach of the nav bar.
    Grid {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        x: 24
        width: parent.width - 48
        columns: 4
        columnSpacing: (width - 4 * 64) / 3
        rowSpacing: 20

        Repeater {
            model: root.apps

            AppIcon {
                required property var modelData
                required property int index
                place: index
                badge: root.keyed && index < 10 ? String((index + 1) % 10) : ""
                name: modelData.name
                glyph: modelData.glyph
                tint: modelData.tint
                onClicked: PhonePanel.goTo(modelData.id)
            }
        }
    }
}
