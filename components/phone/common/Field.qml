import QtQuick
import qs.core

// A one-line text box on the phone, with a grey placeholder while empty.
// Enter sends `accepted`; the phone's Esc still reaches the phone.
Rectangle {
    id: root

    property alias text: input.text
    property string placeholder
    property alias input: input
    signal accepted(string text)

    function focusIn() {
        input.forceActiveFocus();
    }

    width: parent?.width ?? 0
    height: 40
    radius: 12
    color: Qt.rgba(1, 1, 1, 0.12)
    border.width: input.activeFocus ? 1 : 0
    border.color: Theme.accent

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: "white"
        selectionColor: Theme.accent
        selectedTextColor: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(14)
        onAccepted: root.accepted(text)
    }
    Text {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === ""
        text: root.placeholder
        color: Qt.rgba(1, 1, 1, 0.45)
        font: input.font
        elide: Text.ElideRight
    }
}
