import QtQuick
import qs.core
import qs.services

// What's playing. Click to play/pause. Hidden when no player has a track.
Item {
    visible: Media.title !== ""
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 6

        Glyph {
            text: String.fromCodePoint(Media.playing ? 0xF03E4 : 0xF040A) // pause : play
            color: Theme.accent
        }

        Label {
            width: Math.min(implicitWidth, 320)
            elide: Text.ElideRight
            color: Theme.subtext
            text: Media.artist !== "" ? Media.title + " — " + Media.artist : Media.title
            // Track titles come from whatever file is playing: never markup.
            textFormat: Text.PlainText
        }
    }

    // A sibling of the row, not inside it: a Row positions its children, so
    // a child sized from the Row would make it re-layout forever.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Media.togglePlaying()
    }
}
