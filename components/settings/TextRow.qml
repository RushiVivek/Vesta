import QtQuick
import qs.core

// A line of text, saved when Enter is pressed or the field loses focus (Tab
// away, or Esc to stop typing). Clicking or reaching it selects the text, so
// typing replaces it. The page writes the setting in onCommitted.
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
        font.pixelSize: Theme.body(13)
    }

    ModeFrame {
        role: "control"
        id: fieldBox
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(260, root.width - 140)
        height: 28
        radius: Theme.radius - 3
        color: Theme.surface
        borderWidth: 1
        borderColor: field.activeFocus ? Theme.accent : "transparent"

        TextInput {
            id: field
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: fieldBox.foreground
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
            activeFocusOnTab: true
            Keys.onEscapePressed: root.forceActiveFocus()
            // After the click has placed the cursor, or it would undo this.
            onActiveFocusChanged: {
                if (activeFocus)
                    Qt.callLater(selectAll);
            }
            // Follows the setting (a hand edit of the file) except mid-typing.
            // RestoreNone: letting go must keep the text, not put back the
            // empty one from before the binding.
            Binding on text {
                value: root.text
                when: !field.activeFocus
                restoreMode: Binding.RestoreNone
            }
            onEditingFinished: root.committed(text)

            Text {
                visible: field.text === "" && !field.activeFocus
                anchors.verticalCenter: parent.verticalCenter
                text: root.placeholder
                color: fieldBox.muted
                font: field.font
            }
        }
    }
}
