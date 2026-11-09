import QtQuick
import qs.core

// An app on the home screen: a tile with its icon, and its name under it.
// The mode draws the tile (Normal: rounded, in the app's own colour), the
// number badge and a box behind the name (Normal: none).
Item {
    id: root

    property string name
    property int glyph
    property color tint
    // Its place on the home screen, for a mode that colours tiles in turn.
    property int place: 0
    // Its number key on the home screen ("" = none shown).
    property string badge
    signal clicked

    width: 64
    height: 64 + 22

    ModeFrame {
        id: tile
        role: "tile"
        index: root.place
        width: 64
        height: 64
        radius: 18
        color: root.tint
        borderWidth: 0
        textColor: "white"
        scale: mouse.pressed ? 0.92 : 1

        Behavior on scale {
            NumberAnimation {
                duration: 90
            }
        }

        Text {
            // Centred clear of the frame's shadow.
            x: (parent.width - tile.inset - width) / 2
            y: (parent.height - tile.inset - height) / 2
            text: String.fromCodePoint(root.glyph)
            color: tile.foreground
            font.family: Theme.iconFont
            font.pixelSize: 30
        }

        ModeFrame {
            id: badgeBox
            role: "badge"
            visible: root.badge !== ""
            anchors.right: parent.right
            anchors.top: parent.top
            // A mode's bigger badge grows out from the same corner.
            anchors.margins: -4 - padding
            width: 20 + 2 * padding
            height: 20 + 2 * padding
            radius: 10
            color: Qt.rgba(0, 0, 0, 0.7)
            borderWidth: 0
            textColor: "white"

            Text {
                anchors.centerIn: parent
                text: root.badge
                color: badgeBox.foreground
                font.family: Theme.titleFont
                font.pixelSize: Theme.title(11)
                font.weight: Theme.titleWeight
            }
        }
    }

    // The name, on the mode's tag (Normal: none). A long name in a mode's
    // wider letters shrinks to fit.
    ModeFrame {
        id: nameTag
        role: "tag"
        anchors.top: tile.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: tile.horizontalCenter
        width: label.width + 2 * padding
        height: label.height + 2 * padding
        color: "transparent"
        borderWidth: 0
        textColor: "white"

        Text {
            id: label
            x: nameTag.padding
            y: nameTag.padding
            // Every tag the same length, the name centred on it.
            width: 76 - 2 * nameTag.padding
            horizontalAlignment: Text.AlignHCenter
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 8
            text: root.name
            color: nameTag.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            font.capitalization: nameTag.capitalization
            font.weight: nameTag.strong ? Font.ExtraBold : Font.Normal
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
