import QtQuick
import qs.core
import qs.services
import "../../services/lib/specials.js" as S

// Special workspaces: the background apps (name, command, window class).
// Edits are held here as drafts; a draft is saved once it's valid, and until
// then its last saved version stays in effect, with the problem shown under it.
Page {
    id: root

    title: "Special workspaces"

    // [{ name, command, class, orig }]: `orig` is the saved entry it came from
    // (null for a new one), kept in effect while the draft is invalid.
    property var drafts: []

    Component.onCompleted: drafts = Specials.apps.map(a => Object.assign({ orig: a }, a))

    // Open windows' classes, to fill the class from.
    readonly property var classes: Array.from(new Set(Windows.list.map(w => w.appClass).filter(c => c !== ""))).sort().map(c => ({ id: c, name: c }))

    readonly property var errors: S.draftErrors(drafts)

    // Writes every valid draft, and the saved version of each invalid one
    // (S.savedFromDrafts); valid drafts become the saved version.
    function save() {
        const next = S.savedFromDrafts(drafts);
        const errs = S.draftErrors(drafts);
        drafts = drafts.map((d, i) => errs[i] === "" ? Object.assign({}, d, { orig: S.draftFields(d) }) : d);
        Settings.specialApps = next;
    }

    function edit(i: int, key: string, value: string) {
        if (drafts[i][key] === value)
            return;
        const next = drafts.slice();
        next[i] = Object.assign({}, next[i]);
        next[i][key] = value;
        drafts = next;
        save();
    }

    function add() {
        drafts = drafts.concat([{ name: "", command: "", class: "", orig: null }]);
    }

    function remove(i: int) {
        drafts = drafts.filter((_, j) => j !== i);
        save();
    }

    component Link: Text {
        signal clicked
        color: Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.underline: true
        HoverHandler {
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: parent.clicked()
        }
    }

    Section {
        title: "Background apps"
    }
    Text {
        width: parent?.width ?? 0
        wrapMode: Text.Wrap
        text: "Apps kept running in their own special workspace, picked from SUPER+B or the launcher. A window with the class below is moved there however it was started."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 12
        bottomPadding: 8
    }

    Repeater {
        // By count, so saving a field doesn't rebuild the rows (and drop the
        // focus a click just gave the next field); only adding or removing does.
        model: root.drafts.length

        Column {
            id: entry
            readonly property var modelData: root.drafts[index] ?? ({ name: "", command: "", class: "", orig: null })
            required property int index
            readonly property string error: root.errors[index] ?? ""
            width: parent?.width ?? 0
            spacing: 2
            bottomPadding: 12

            TextRow {
                label: "Name"
                text: entry.modelData.name
                placeholder: "e.g. music"
                onCommitted: t => root.edit(entry.index, "name", t)
            }
            TextRow {
                label: "Command"
                text: entry.modelData.command
                placeholder: "e.g. fooyin"
                onCommitted: t => root.edit(entry.index, "command", t)
            }
            TextRow {
                label: "Window class"
                text: entry.modelData.class
                placeholder: "e.g. fooyin"
                onCommitted: t => root.edit(entry.index, "class", t)
            }
            ChoiceRow {
                visible: root.classes.length > 0
                label: "From an open window"
                model: root.classes
                current: entry.modelData.class
                searchable: true
                onPicked: id => root.edit(entry.index, "class", id)
            }
            Text {
                visible: entry.error !== ""
                text: entry.error + (entry.modelData.orig ? " — the saved version stays in use" : " — not saved yet")
                color: Theme.urgent
                font.family: Theme.fontFamily
                font.pixelSize: 12
            }
            Link {
                text: "Remove"
                onClicked: root.remove(entry.index)
            }
        }
    }

    Link {
        text: "Add app"
        onClicked: root.add()
    }
}
