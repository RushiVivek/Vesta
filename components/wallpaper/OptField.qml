import QtQuick
import qs.core

// A settings row: a label and a text box (OptInput).
Row {
    id: root

    property string label
    property string value
    property string placeholder
    property bool secret: false
    signal committed(string text)

    spacing: 16
    height: 34

    Text {
        width: 190
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        elide: Text.ElideRight
    }

    OptInput {
        width: root.width - 206
        value: root.value
        placeholder: root.placeholder
        secret: root.secret
        onCommitted: text => root.committed(text)
    }
}
