import QtQuick
import qs.core

// A line of text, saved when Enter is pressed or the field loses focus. The
// page writes the setting in onCommitted.
Item {
    id: root

    property string label
    property string text
    property string placeholder
    signal committed(string t)

    width: parent?.width ?? 0
    implicitHeight: 40

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: 13
    }

    Rectangle {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(260, root.width - 140)
        height: 28
        radius: Theme.radius - 3
        color: Theme.surface
        border.width: 1
        border.color: field.activeFocus ? Theme.accent : "transparent"

        TextInput {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: Theme.text
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: 12
            // Follows the setting (a hand edit of the file) except mid-typing.
            Binding on text {
                value: root.text
                when: !field.activeFocus
            }
            onEditingFinished: root.committed(text)

            Text {
                visible: field.text === "" && !field.activeFocus
                anchors.verticalCenter: parent.verticalCenter
                text: root.placeholder
                color: Theme.subtext
                font: field.font
            }
        }
    }
}
