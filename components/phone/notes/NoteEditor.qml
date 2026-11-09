import QtQuick
import qs.core
import qs.services
import "../common"

// Editing a note: plain text (Markdown stays as typed), saved as you type.
// Esc or back returns to the list. The bin moves the note to the trash.
Item {
    id: root

    property bool confirmDelete: false
    // Set while the text is put in from the file, so that isn't an edit.
    property bool loading: false

    function show(t: string) {
        loading = true;
        const pos = edit.cursorPosition;
        edit.text = t;
        edit.cursorPosition = Math.min(pos, t.length);
        loading = false;
    }

    Connections {
        target: Notes
        function onReloaded(t) {
            root.show(t);
        }
    }

    Component.onCompleted: {
        show(Notes.text);
        edit.forceActiveFocus();
        edit.cursorPosition = edit.length;
    }

    Item {
        id: top
        width: parent.width
        height: 40

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Notes.dirty ? "Saving…" : "Saved"
            color: Qt.rgba(1, 1, 1, 0.55)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(12)
        }
        PillButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            danger: root.confirmDelete
            glyph: 0xF09E7 // delete-outline
            text: root.confirmDelete ? "Move to trash?" : ""
            onClicked: {
                if (!root.confirmDelete) {
                    root.confirmDelete = true;
                    return;
                }
                Notes.trash(Notes.current);
                PhonePanel.back();
            }
        }
    }

    Flickable {
        id: flick
        anchors.top: top.bottom
        anchors.topMargin: 8
        anchors.bottom: parent.bottom
        width: parent.width
        contentHeight: Math.max(edit.implicitHeight, height)
        clip: true

        // Keeps the cursor in view while typing.
        function ensureVisible(r: rect) {
            if (contentY >= r.y)
                contentY = r.y;
            else if (contentY + height <= r.y + r.height)
                contentY = r.y + r.height - height;
        }

        TextEdit {
            id: edit
            width: flick.width
            height: Math.max(implicitHeight, flick.height)
            wrapMode: TextEdit.Wrap
            textFormat: TextEdit.PlainText
            // Not typable until the note has been read from its file.
            readOnly: !Notes.known
            color: "white"
            selectionColor: Theme.accent
            selectedTextColor: Theme.onAccent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(15)
            onTextChanged: if (!root.loading) Notes.edit(text)
            onCursorRectangleChanged: flick.ensureVisible(cursorRectangle)

            Text {
                visible: edit.text === ""
                text: "Start typing…"
                color: Qt.rgba(1, 1, 1, 0.4)
                font: edit.font
            }
        }
    }
}
