import QtQuick
import qs.core
import qs.services
import "../../../services/lib/weather.js" as W

// One line for the home screen: the weather icon and temperature. Holds
// Weather.wantedBy while it's built, so the reading stays fresh.
Row {
    id: root

    readonly property var now: Weather.data?.now ?? null

    Component.onCompleted: Weather.wantedBy++
    Component.onDestruction: Weather.wantedBy--

    spacing: 8

    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now ? String.fromCodePoint(W.describe(root.now.code, root.now.isDay).icon) : ""
        color: "white"
        font.family: Theme.iconFont
        font.pixelSize: 22
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now && root.now.temp !== null ? root.now.temp + "°" : ""
        color: "white"
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(17)
        font.weight: Font.DemiBold
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.now ? W.describe(root.now.code, root.now.isDay).label : ""
        color: Qt.rgba(1, 1, 1, 0.8)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
    }
}
