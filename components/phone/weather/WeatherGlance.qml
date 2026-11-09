import QtQuick
import qs.core
import qs.services
import "../../../services/lib/weather.js" as W

// One line for the home screen: the weather icon and temperature. Holds
// Weather.wantedBy while it's built, so the reading stays fresh.
Row {
    id: root

    readonly property var now: Weather.data?.now ?? null
    // Its text colours and letters, from the box it sits on.
    property color ink: "white"
    property color quiet: Qt.rgba(1, 1, 1, 0.8)
    property int capitalization: Font.MixedCase
    property bool strong: false

    Component.onCompleted: Weather.wantedBy++
    Component.onDestruction: Weather.wantedBy--

    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now ? String.fromCodePoint(W.describe(root.now.code, root.now.isDay).icon) : ""
        color: root.ink
        font.family: Theme.iconFont
        font.pixelSize: 22
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now && root.now.temp !== null ? root.now.temp + "°" : ""
        color: root.ink
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(17)
        font.weight: root.strong ? Font.ExtraBold : Font.DemiBold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now ? W.describe(root.now.code, root.now.isDay).label : ""
        color: root.quiet
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
        font.capitalization: root.capitalization
        font.weight: root.strong ? Font.Bold : Font.Normal
    }
}
