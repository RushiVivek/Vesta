import QtQuick
import qs.core

// One toggle: icon, title, and its state underneath. "On" tiles take the
// accent colour. `hasMore` adds a › that opens the tile's list.
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property bool on: false
    property bool hasMore: false
    signal clicked
    signal moreClicked

    readonly property color fg: on ? Theme.onAccent : Theme.text

    implicitHeight: 48
    radius: Theme.radius
    color: on ? Theme.accent : (mouse.containsMouse ? Theme.overlay : Theme.surface)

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
            font.pixelSize: 13
            font.weight: Font.DemiBold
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
            font.pixelSize: 11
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
            font.pixelSize: 18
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
