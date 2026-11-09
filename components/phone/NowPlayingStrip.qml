import QtQuick
import qs.core
import qs.services

// What's playing, on the home screen: cover, title, artist, play/pause and
// next. A click anywhere else on it opens Music.
Rectangle {
    id: root

    height: 64
    radius: 16
    color: Qt.rgba(0, 0, 0, 0.35)

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: PhonePanel.goTo("music")
    }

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
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            font.weight: Font.DemiBold
        }
        Text {
            width: parent.width
            text: Media.artist
            textFormat: Text.PlainText
            elide: Text.ElideRight
            color: Qt.rgba(1, 1, 1, 0.7)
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
            onClicked: Media.togglePlaying()
        }
        TopButton {
            visible: Media.canGoNext
            glyph: 0xF04AD // skip-next
            tip: "Next"
            color: "transparent"
            onClicked: Media.next()
        }
    }
}
