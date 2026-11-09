import QtQuick
import qs.core

// A heading in the settings view, with an optional line of help under it.
// A `group` heading (This profile / All profiles) is bigger, with a rule
// above it.
Column {
    id: root

    property string title
    property string note
    property bool group: false

    topPadding: group ? 16 : 10
    spacing: 4

    Rectangle {
        visible: root.group
        width: root.width
        height: 1
        color: Qt.rgba(1, 1, 1, 0.12)
    }

    Text {
        topPadding: root.group ? 6 : 0
        text: root.title
        color: root.group ? Theme.text : Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(root.group ? 18 : 15)
        font.weight: root.group ? Font.Bold : Font.DemiBold
    }

    Text {
        visible: root.note !== ""
        width: root.width
        text: root.note
        wrapMode: Text.Wrap
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(12)
    }
}
