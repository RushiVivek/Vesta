import QtQuick
import qs.core
import qs.services

// What's playing, on the home screen: cover, title, artist, play/pause and
// next. A click anywhere else on it opens Music. The mode draws it (Normal:
// a dark rounded strip; a mode's speech bubble may add a tail below).
ModeFrame {
    id: root

    role: "bubble"
    height: 64 + extraHeight
    radius: 16
    color: Qt.rgba(0, 0, 0, 0.35)
    borderWidth: 0
    textColor: "white"
    mutedColor: Qt.rgba(1, 1, 1, 0.7)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: PhonePanel.goTo("music")
    }

    // The strip itself, above any tail.
    Item {
        width: parent.width
        height: 64

        Rectangle {
            id: cover
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            width: 44
            height: 44
            radius: 8
            color: Theme.surface
            clip: true

            Image {
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 88
            }
        }

        Column {
            anchors.left: cover.right
            anchors.right: buttons.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 8

            Text {
                width: parent.width
                text: Media.title
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(14)
                font.weight: root.strong ? Font.ExtraBold : Font.DemiBold
            }
            Text {
                width: parent.width
                text: Media.artist
                textFormat: Text.PlainText
                elide: Text.ElideRight
                color: root.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
            }
        }

        Row {
            id: buttons
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.rightMargin: 8

            TopButton {
                glyph: Media.playing ? 0xF03E4 : 0xF040A // pause : play
                tip: Media.playing ? "Pause" : "Play"
                color: "transparent"
                textColor: root.foreground
                onClicked: Media.togglePlaying()
            }
            TopButton {
                visible: Media.canGoNext
                glyph: 0xF04AD // skip-next
                tip: "Next"
                color: "transparent"
                textColor: root.foreground
                onClicked: Media.next()
            }
        }
    }
}
