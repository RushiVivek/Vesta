import QtQuick
import qs.core
import qs.services
import "../../../services/lib/lyrics.js" as L

// Lyrics, karaoke style: a slim header (cover, song, small controls), then
// the lines with the one being sung large and bright, kept in the middle.
// With word-by-word timing, the sung line fills in as it's sung. Tapping a
// line jumps the song there. Plain lyrics just scroll.
Item {
    id: root

    Item {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 20
        anchors.rightMargin: 12
        height: 56

        Rectangle {
            id: cover
            anchors.verticalCenter: parent.verticalCenter
            width: 48
            height: 48
            radius: 8
            color: Theme.surface
            clip: true

            Image {
                anchors.fill: parent
                source: Media.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 96
            }
        }

        Column {
            anchors.left: cover.right
            anchors.right: controls.left
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 10
            anchors.rightMargin: 6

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

        MiniControls {
            id: controls
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    Text {
        anchors.centerIn: list
        visible: Lyrics.state !== "found"
        text: Lyrics.state === "looking" ? "…" : "No lyrics"
        color: Qt.rgba(1, 1, 1, 0.6)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(16)
    }

    ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        clip: true
        spacing: 12
        model: Lyrics.lines
        // Synced lyrics keep the sung line in the middle; room above and
        // below lets the first and last lines get there.
        header: Item {
            height: Lyrics.timed ? list.height / 2 : 0
        }
        footer: Item {
            height: Lyrics.timed ? list.height / 2 : 0
        }
        highlightRangeMode: ListView.NoHighlightRange

        delegate: Text {
            required property var modelData
            required property int index
            readonly property bool now: index === Lyrics.current

            // The line being sung with word timing fills in word by word.
            readonly property bool karaoke: now && modelData.words !== undefined

            width: list.width
            wrapMode: Text.Wrap
            text: karaoke ? L.karaoke(modelData.words, Media.position, "#ffffff", "#8cffffff")
                : modelData.text === "" ? " " : modelData.text
            textFormat: karaoke ? Text.StyledText : Text.PlainText
            color: !Lyrics.timed || now ? "white" : Qt.rgba(1, 1, 1, 0.55)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(now ? 20 : 16)
            font.weight: now ? Font.DemiBold : Font.Normal

            Behavior on font.pixelSize {
                NumberAnimation {
                    duration: 150
                }
            }

            MouseArea {
                anchors.fill: parent
                enabled: Lyrics.timed && Media.canSeek
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Media.seek(parent.modelData.t)
            }
        }

        // Keep the sung line in the middle, smoothly.
        NumberAnimation {
            id: glide
            target: list
            property: "contentY"
            duration: 250
            easing.type: Easing.OutCubic
        }
        // When you last scrolled the lyrics yourself: they leave you alone
        // while you do, and for a few seconds after.
        property real scrolledAt: 0
        onMovementStarted: scrolledAt = Date.now()
        onMovementEnded: scrolledAt = Date.now()

        function follow() {
            if (!Lyrics.timed || Lyrics.current < 0 || !visible || moving || !L.follows(scrolledAt, Date.now()))
                return;
            const from = contentY;
            positionViewAtIndex(Lyrics.current, ListView.Center);
            const to = contentY;
            contentY = from;
            glide.stop();
            glide.from = from;
            glide.to = to;
            glide.start();
        }
        Connections {
            target: Lyrics
            function onCurrentChanged() {
                list.follow();
            }
        }
        onVisibleChanged: if (visible)
            Qt.callLater(() => positionViewAtIndex(Math.max(0, Lyrics.current), ListView.Center))
    }
}
