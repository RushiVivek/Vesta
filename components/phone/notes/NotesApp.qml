import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/notes.js" as N

// The Notes app: the notes, newest first (title, first line, when), and +
// for a new one. Tap a note to edit it. Keys on the list: N a new note,
// ↑/↓ and Enter to open one, Delete twice to move it to the trash.
Item {
    id: root

    readonly property bool editing: PhonePanel.sub === "edit" && Notes.current !== ""
    property int pick: 0
    // The note Delete was pressed on once (a second press trashes it).
    property string confirmPath: ""

    readonly property string keyHints: editing ? "Esc back to the list · saved as you type"
        : "N new · ↑↓ pick · Enter open · Del trash"

    Component.onCompleted: Notes.refresh()
    // Rebuilt when the phone is pinned: the note stays open, only saved.
    Component.onDestruction: Notes.saveNow()

    function open(path: string) {
        Notes.openNote(path);
        PhonePanel.enter("edit");
    }

    function add() {
        Notes.newNote();
        PhonePanel.enter("edit");
    }

    function handleKey(event: var): bool {
        if (editing)
            return false;
        if (event.key !== Qt.Key_Delete)
            confirmPath = "";
        if (event.key === Qt.Key_Delete && Notes.notes.length > 0) {
            const n = Notes.notes[Math.min(pick, Notes.notes.length - 1)];
            if (confirmPath === n.path) {
                Notes.trash(n.path);
                confirmPath = "";
                pick = Math.max(0, pick - 1);
            } else {
                confirmPath = n.path;
            }
            return true;
        }
        if (event.key === Qt.Key_N) {
            add();
            return true;
        }
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            pick = Math.max(0, Math.min(Notes.notes.length - 1, pick + (event.key === Qt.Key_Down ? 1 : -1)));
            list.positionViewAtIndex(pick, ListView.Contain);
            return true;
        }
        if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && Notes.notes.length > 0) {
            open(Notes.notes[Math.min(pick, Notes.notes.length - 1)].path);
            return true;
        }
        return false;
    }

    // "Today 14:05", "Yesterday", "3 Nov".
    function when(secs: real): string {
        const d = new Date(secs * 1000), now = new Date();
        const days = Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000);
        if (days === 0)
            return "Today " + Qt.formatTime(d, Settings.clock24h ? "HH:mm" : "h:mm AP");
        if (days === 1)
            return "Yesterday";
        return Qt.formatDate(d, d.getFullYear() === now.getFullYear() ? "d MMM" : "d MMM yyyy");
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
    }

    Item {
        anchors.fill: parent
        anchors.margins: 16
        visible: !root.editing

        Text {
            anchors.centerIn: parent
            visible: Notes.notes.length === 0
            text: "No notes yet"
            color: Qt.rgba(1, 1, 1, 0.6)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(15)
        }

        ListView {
            id: list
            anchors.fill: parent
            anchors.bottomMargin: 56
            clip: true
            spacing: 8
            model: Notes.notes

            delegate: Rectangle {
                required property var modelData
                required property int index
                width: ListView.view.width
                height: 68
                radius: 16
                color: modelData.path === root.confirmPath ? Theme.urgent : tap.containsMouse || index === root.pick ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.1)

                Column {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 14
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        width: parent.width
                        text: N.titleOf(modelData.head)
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: "white"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(15)
                        font.weight: Font.DemiBold
                    }
                    Text {
                        width: parent.width
                        text: modelData.path === root.confirmPath ? "Press Delete again to move it to the trash"
                            : [root.when(modelData.mtime), N.previewOf(modelData.head)].filter(s => s !== "").join("  ·  ")
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        color: Qt.rgba(1, 1, 1, 0.6)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(12)
                    }
                }
                MouseArea {
                    id: tap
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.open(modelData.path)
                }
            }
        }

        PillButton {
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            primary: true
            glyph: 0xF0415 // plus
            text: "Note"
            onClicked: root.add()
        }
    }

    Loader {
        anchors.fill: parent
        anchors.margins: 16
        active: root.editing
        sourceComponent: NoteEditor {}
    }
}
