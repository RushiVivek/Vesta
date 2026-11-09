import QtQuick
import Quickshell.Services.Mpris
import qs.core
import qs.services

// Now playing: the big cover, title, artist — album, the progress bar and
// the controls. Shuffle, repeat, previous and next show only when the
// player supports them.
Item {
    id: root

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 48
        spacing: 14

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(320, parent.width)
            height: width
            radius: 16
            color: Theme.surface
            clip: true

            Image {
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 640
            }
        }

        Column {
            width: parent.width
            spacing: 2

            Text {
                width: parent.width
                text: Media.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: "white"
                font.family: Theme.titleFont
                font.pixelSize: Theme.title(20)
                font.weight: Theme.titleWeight
            }
            Text {
                width: parent.width
                text: Media.album !== "" ? Media.artist + " — " + Media.album : Media.artist
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: Qt.rgba(1, 1, 1, 0.7)
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
            }
        }

        Progress {
            width: parent.width
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 18

            ControlButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.shuffleSupported
                glyph: 0xF049D // shuffle
                dim: !Media.shuffle
                onClicked: Media.toggleShuffle()
            }
            ControlButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.canGoPrevious
                glyph: 0xF04AE // skip-previous
                size: 30
                onClicked: Media.previous()
            }
            ControlButton {
                anchors.verticalCenter: parent.verticalCenter
                glyph: Media.playing ? 0xF03E4 : 0xF040A // pause : play
                size: 40
                filled: true
                onClicked: Media.togglePlaying()
            }
            ControlButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.canGoNext
                glyph: 0xF04AD // skip-next
                size: 30
                onClicked: Media.next()
            }
            ControlButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Media.loopSupported
                // repeat-off / repeat (playlist) / repeat-once (track)
                glyph: Media.loopState === MprisLoopState.Playlist ? 0xF0456
                    : Media.loopState === MprisLoopState.Track ? 0xF0458 : 0xF0457
                dim: Media.loopState === MprisLoopState.None
                onClicked: Media.cycleLoop()
            }
        }
    }
}
