import QtQuick
import QtQuick.Effects
import qs.core
import qs.services

// The Music app: the blurred cover behind everything, a player switcher
// when several players are open, and two tabs, Now playing and Lyrics.
Item {
    id: root

    // Keeps the position ticking and the lyrics looked up while it shows.
    Component.onCompleted: {
        Media.trackingPosition = true;
        Lyrics.wanted = true;
    }
    Component.onDestruction: {
        Media.trackingPosition = false;
        Lyrics.wanted = false;
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.base
    }

    Image {
        id: art
        anchors.fill: parent
        source: Media.artUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: 400
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: art
        visible: art.status === Image.Ready
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        brightness: -0.4
    }

    PlayerSwitch {
        id: switcher
        anchors.top: parent.top
        anchors.topMargin: 22
        anchors.horizontalCenter: parent.horizontalCenter
        z: 2
    }

    Text {
        anchors.centerIn: parent
        visible: Media.player === null
        text: "Nothing playing"
        color: Qt.rgba(1, 1, 1, 0.7)
        font.family: Theme.fontFamily
        font.pixelSize: 16
    }

    Item {
        anchors.fill: parent
        anchors.topMargin: 64
        anchors.bottomMargin: 56
        visible: Media.player !== null

        NowPlaying {
            anchors.fill: parent
            visible: PhonePanel.musicTab === "now"
        }
        LyricsView {
            anchors.fill: parent
            visible: PhonePanel.musicTab === "lyrics"
        }
    }

    Row {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 8
        visible: Media.player !== null

        Repeater {
            model: [{ id: "now", name: "Now playing" }, { id: "lyrics", name: "Lyrics" }]

            Rectangle {
                required property var modelData
                readonly property bool on: PhonePanel.musicTab === modelData.id
                width: label.implicitWidth + 28
                height: 32
                radius: 16
                color: on ? Qt.rgba(1, 1, 1, 0.22) : "transparent"

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: parent.modelData.name
                    color: parent.on ? "white" : Qt.rgba(1, 1, 1, 0.65)
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: parent.on ? Font.DemiBold : Font.Normal
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: PhonePanel.musicTab = parent.modelData.id
                }
            }
        }
    }
}
