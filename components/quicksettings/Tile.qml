import QtQuick
import qs.core

// One toggle: icon, title, and its state underneath. "On" tiles take the
// accent colour. `hasMore` adds a › that opens the tile's list.
ModeFrame {
    id: root

    role: "control"
    active: on

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool hasMore: false
    signal clicked
    signal moreClicked

    // The text colour: what the mode's control frame says reads on it
    // (Normal: onAccent when on, else the text colour).
    readonly property color fg: foreground

    implicitHeight: 48
    radius: Theme.radius
    color: on ? Theme.accent : (mouse.containsMouse ? Theme.overlay : Theme.surface)
    borderWidth: 0
    textColor: on ? Theme.onAccent : Theme.text

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Text {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        horizontalAlignment: Text.AlignHCenter
        text: root.icon
        color: root.fg
        font.family: Theme.iconFont
        font.pixelSize: 18
    }

    Column {
        anchors.left: glyph.right
        anchors.leftMargin: 10
        anchors.right: more.visible ? more.left : parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: root.title
            textFormat: Text.PlainText
            color: root.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            font.weight: root.strong ? Font.ExtraBold : Font.DemiBold
            font.capitalization: root.capitalization
            // A mode's bolder capitals can run wider than the tile.
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 10
            elide: Text.ElideRight
        }
        Text {
            width: parent.width
            text: root.subtitle
            // Shows network and device names, which their owners choose.
            textFormat: Text.PlainText
            color: root.fg
            opacity: 0.75
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            elide: Text.ElideRight
        }
    }

    // Its own click area, above the tile's: › opens the list, the rest toggles.
    Rectangle {
        id: more
        visible: root.hasMore
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 32
        radius: Theme.radius - 4
        color: moreMouse.containsMouse ? Qt.rgba(0, 0, 0, 0.15) : "transparent"

        Text {
            anchors.centerIn: parent
            text: "›"
            color: root.fg
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(18)
        }
        MouseArea {
            id: moreMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.moreClicked()
        }
    }
}
