import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/weather.js" as W

// The Weather app: now (temperature, feels like, humidity, wind), the next
// hours, and the week. Asks you to pick a city in Settings until one is set.
// Keys: R refreshes, S opens Settings → Phone.
Item {
    id: root

    readonly property var d: Weather.data
    readonly property string wind: Weather.shownUnits === "f" ? " mph" : " km/h"

    Component.onCompleted: Weather.wantedBy++
    Component.onDestruction: Weather.wantedBy--

    readonly property string keyHints: Weather.set ? "R refresh · S settings" : "S settings"

    function handleKey(event: var): bool {
        if (event.key === Qt.Key_R && Weather.set) {
            Weather.fetch();
            return true;
        }
        if (event.key === Qt.Key_S) {
            openSettings();
            return true;
        }
        return false;
    }

    function openSettings() {
        if (PhonePanel.centre)
            PhonePanel.close();
        SettingsPanel.show("phone");
    }

    function temp(v: var): string {
        return v === null || v === undefined ? "–" : v + "°";
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
    }

    // Not set up yet.
    Column {
        anchors.centerIn: parent
        width: parent.width - 64
        spacing: 16
        visible: !Weather.set

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: String.fromCodePoint(0xF0595) // weather-partly-cloudy
            color: "white"
            font.family: Theme.iconFont
            font.pixelSize: 72
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "Set your city"
            color: "white"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(18)
            font.weight: Theme.titleWeight
        }
        PillButton {
            anchors.horizontalCenter: parent.horizontalCenter
            primary: true
            text: "Open settings"
            onClicked: root.openSettings()
        }
    }

    Text {
        anchors.centerIn: parent
        visible: Weather.set && root.d === null
        text: Weather.state === "error" ? "Couldn't reach Open-Meteo" : "Loading…"
        color: Qt.rgba(1, 1, 1, 0.7)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 16
        visible: Weather.set && root.d !== null
        contentHeight: body.height
        clip: true

        Column {
            id: body
            width: parent.width
            spacing: 18

            Column {
                width: parent.width
                spacing: 2

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: Settings.weatherPlace.split(",")[0]
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: "white"
                    font.family: Theme.titleFont
                    font.pixelSize: Theme.title(20)
                    font.weight: Theme.titleWeight
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.d ? String.fromCodePoint(W.describe(root.d.now.code, root.d.now.isDay).icon) : ""
                        color: "white"
                        font.family: Theme.iconFont
                        font.pixelSize: 56
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.temp(root.d?.now.temp)
                        color: "white"
                        font.family: Theme.titleFont
                        font.pixelSize: Theme.title(64)
                        font.weight: Theme.titleWeight
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: root.d ? W.describe(root.d.now.code, root.d.now.isDay).label : ""
                    color: Qt.rgba(1, 1, 1, 0.85)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(15)
                }
            }

            // Feels like · humidity · wind
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 18

                Repeater {
                    model: root.d ? [
                        { glyph: 0xF050F, text: "Feels " + root.temp(root.d.now.feels) },
                        { glyph: 0xF058E, text: root.d.now.humidity === null ? "–" : root.d.now.humidity + "%" },
                        { glyph: 0xF059D, text: root.d.now.wind === null ? "–" : root.d.now.wind + root.wind }
                    ] : []

                    Row {
                        required property var modelData
                        spacing: 4

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: String.fromCodePoint(parent.modelData.glyph)
                            color: Qt.rgba(1, 1, 1, 0.7)
                            font.family: Theme.iconFont
                            font.pixelSize: 16
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: parent.modelData.text
                            color: Qt.rgba(1, 1, 1, 0.85)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(13)
                        }
                    }
                }
            }

            // The next hours, side by side.
            Rectangle {
                width: parent.width
                height: 96
                radius: 18
                color: Qt.rgba(1, 1, 1, 0.1)

                ListView {
                    anchors.fill: parent
                    anchors.margins: 8
                    orientation: ListView.Horizontal
                    clip: true
                    model: root.d?.hours ?? []

                    delegate: Column {
                        required property var modelData
                        width: 52
                        spacing: 4

                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: Settings.clock24h ? parent.modelData.time : Qt.formatTime(new Date(2000, 0, 1, Number(parent.modelData.time.slice(0, 2))), "h AP")
                            color: Qt.rgba(1, 1, 1, 0.65)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(11)
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: String.fromCodePoint(W.describe(parent.modelData.code, parent.modelData.isDay).icon)
                            color: "white"
                            font.family: Theme.iconFont
                            font.pixelSize: 22
                        }
                        Text {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: root.temp(parent.modelData.temp)
                            color: "white"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(13)
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }

            // The week: day, icon, rain chance, low – high.
            Rectangle {
                width: parent.width
                height: week.height + 16
                radius: 18
                color: Qt.rgba(1, 1, 1, 0.1)

                Column {
                    id: week
                    x: 14
                    y: 8
                    width: parent.width - 28

                    Repeater {
                        model: root.d?.days ?? []

                        Item {
                            required property var modelData
                            required property int index
                            width: week.width
                            height: 36

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 64
                                text: parent.index === 0 ? "Today" : Qt.formatDate(new Date(parent.modelData.date + "T12:00"), "ddd")
                                color: "white"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.body(14)
                            }
                            Text {
                                x: 70
                                anchors.verticalCenter: parent.verticalCenter
                                text: String.fromCodePoint(W.describe(parent.modelData.code, true).icon)
                                color: "white"
                                font.family: Theme.iconFont
                                font.pixelSize: 20
                            }
                            Text {
                                x: 100
                                anchors.verticalCenter: parent.verticalCenter
                                visible: (parent.modelData.rain ?? 0) >= 20
                                text: parent.modelData.rain + "%"
                                color: "#8cc8ff"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.body(12)
                            }
                            Text {
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.temp(parent.modelData.min) + "  " + root.temp(parent.modelData.max)
                                color: "white"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.body(14)
                                font.features: { "tnum": 1 }
                            }
                        }
                    }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: (Weather.state === "loading" ? "Updating…" : Weather.state === "error" ? "Couldn't reach Open-Meteo · tap to retry" : "Updated " + Qt.formatTime(new Date(Weather.fetchedAt), Settings.clock24h ? "HH:mm" : "h:mm AP"))
                color: Qt.rgba(1, 1, 1, 0.55)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Weather.fetch()
                }
            }
        }
    }
}
