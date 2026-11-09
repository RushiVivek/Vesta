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

    // A group heading: plain and big.
    Text {
        visible: root.group
        topPadding: 6
        text: root.title
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(18)
        font.weight: Font.Bold
    }
    // A section heading: in the mode's heading style.
    ModeTitle {
        visible: !root.group
        text: root.title
        textColor: Theme.accent
        pixelSize: 15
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
