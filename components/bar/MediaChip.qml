import QtQuick
import qs.core
import qs.services

// What's playing. Hidden when no player has a track. With the phone
// installed, a click opens its Music app and a middle click plays/pauses;
// without it, any click plays/pauses.
Item {
    visible: Media.title !== ""
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight

    Row {
        id: row
        spacing: 6

        Glyph {
            text: String.fromCodePoint(Media.playing ? 0xF03E4 : 0xF040A) // pause : play
            color: BarColors.emphasis
        }

        Label {
            width: Math.min(implicitWidth, 320)
            elide: Text.ElideRight
            color: BarColors.muted
            text: Media.artist !== "" ? Media.title + " — " + Media.artist : Media.title
            // Track titles come from whatever file is playing: never markup.
            textFormat: Text.PlainText
        }
    }

    // A sibling of the row, not inside it: a Row positions its children, so
    // a child sized from the Row would make it re-layout forever.
    MouseArea {
        readonly property bool hasPhone: Registry.components.indexOf("phone") !== -1
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (hasPhone && mouse.button === Qt.LeftButton)
                PhonePanel.show("music");
            else
                Media.togglePlaying();
        }
    }
}
