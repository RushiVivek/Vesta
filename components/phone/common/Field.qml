import QtQuick
import qs.core

// A one-line text box on the phone, with a grey placeholder while empty.
// Enter sends `accepted`; the phone's Esc still reaches the phone.
ModeFrame {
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
    role: "control"
    color: Qt.rgba(1, 1, 1, 0.12)
    borderWidth: input.activeFocus ? 1 : 0
    borderColor: Theme.accent
    textColor: "white"
    mutedColor: Qt.rgba(1, 1, 1, 0.45)

    TextInput {
        id: input
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        color: root.foreground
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
        color: root.muted
        font.family: input.font.family
        font.pixelSize: input.font.pixelSize
        elide: Text.ElideRight
    }
}
