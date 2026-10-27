import QtQuick
import qs.core

// A heading in the settings view, with an optional line of help under it.
Column {
    id: root

    property string title
    property string note

    topPadding: 10
    spacing: 4

    Text {
        text: root.title
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: 15
        font.weight: Font.DemiBold
    }

    Text {
        visible: root.note !== ""
        width: root.width
        text: root.note
        wrapMode: Text.Wrap
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
    }
}
