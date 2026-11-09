import QtQuick
import Quickshell
import qs.core

// One spotlight result: icon, name, subtitle, and what kind of thing it is
// on the right (App, Action, Vesta, Toggle, Settings, Web, Terminal).
ModeFrame {
    id: root
    role: "control"
    active: selected
    borderWidth: 0

    required property var row
    property bool selected: false
    signal clicked
    signal hovered

    // Glyphs for the rows that aren't apps.
    readonly property int glyph: row.id === "web" ? 0xF059F : row.id === "terminal" ? 0xF018D : (row.icon ?? 0xF0493)

    height: 44
    radius: Theme.radius - 3
    color: selected ? Theme.surface : "transparent"

    Item {
        id: iconBox
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 26
        height: 26

        Image {
            visible: root.row.entry !== undefined
            anchors.fill: parent
            sourceSize.width: 52
            sourceSize.height: 52
            source: root.row.entry ? Quickshell.iconPath(root.row.entry.icon, "application-x-executable") : ""
        }
        Text {
            visible: root.row.entry === undefined
            anchors.centerIn: parent
            text: String.fromCodePoint(root.glyph)
            color: root.selected ? root.emphasis : root.muted
            font.family: Theme.iconFont
            font.pixelSize: 20
        }
    }

    Column {
        anchors.left: iconBox.right
        anchors.leftMargin: 12
        anchors.right: kindLabel.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: root.row.name
            elide: Text.ElideRight
            color: root.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(14)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.Normal
        }
        Text {
            visible: text !== ""
            width: parent.width
            text: root.row.subtitle ?? ""
            elide: Text.ElideRight
            color: root.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(11)
            font.capitalization: root.capitalization
            font.weight: root.strong ? Font.ExtraBold : Font.Normal
        }
    }

    Text {
        id: kindLabel
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.row.kind
        color: root.muted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(11)
        font.capitalization: root.capitalization
        font.weight: root.strong ? Font.ExtraBold : Font.Normal
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered()
        onClicked: root.clicked()
    }
}
