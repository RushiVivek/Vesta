import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/launcher.js" as L

// The spotlight bar (drawn in LauncherWindow): a search field a quarter of
// the way down the monitor; once something is typed, one list of apps, app actions, Vesta
// commands, toggles and Settings pages, then web search and run in
// terminal. ↑/↓ pick, Enter runs, Esc closes, Tab switches to the grid.
Item {
    id: root

    required property AppList appList
    required property Catalog catalog
    property bool shown: false

    readonly property string query: LauncherPanel.query
    readonly property var results: L.rank(appList.apps.concat(appList.actions, catalog.rows), query, LaunchHistory.record)
        .slice(0, 8).concat(L.fixedRows(query))
    property int selected: 0

    function focusInput() {
        input.forceActiveFocus();
    }

    function runRow(r) {
        if (!r)
            return;
        const text = query.trim();
        if (r.kind === "App")
            Apps.launch(r.entry);
        else if (r.kind === "Action")
            Apps.launchAction(r.entry, r.action);
        else if (r.id === "web")
            Apps.webSearch(text);
        else if (r.id === "terminal")
            Apps.runInTerminal(text);
        else {
            // A command, toggle or page closes the launcher itself.
            LaunchHistory.use(r.id);
            r.run();
            return;
        }
        LauncherPanel.close();
    }

    onQueryChanged: selected = 0

    // A quarter of the way down, centred.
    ModeSurface {
        x: Math.round((root.width - width) / 2)
        y: Math.round(root.height / 4)
        width: 600
        height: body.height
        kind: "spotlight"
        shown: root.shown

        ModeFrame {
            id: body
            role: "panel"
            width: 600
            // The frame's inset keeps the field and list clear of a mode's
            // shadow.
            height: field.height + (list.count > 0 ? list.height + 12 : 0) + inset
            radius: Theme.radius + 4
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay

            // Clicks on the bar stay here; outside it they close the launcher.
            MouseArea {
                anchors.fill: parent
            }

            Item {
                id: field
                width: parent.width - body.inset
                height: 56

                Text {
                    id: glass
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: String.fromCodePoint(0xF0349)
                    color: Theme.subtext
                    font.family: Theme.iconFont
                    font.pixelSize: 20
                }
                TextInput {
                    id: input
                    anchors.left: glass.right
                    anchors.leftMargin: 12
                    anchors.right: parent.right
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    text: LauncherPanel.query
                    onTextEdited: LauncherPanel.query = text
                    color: Theme.text
                    selectionColor: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(18)
                    activeFocusOnTab: false
                    focus: true

                    Text {
                        visible: input.text === ""
                        text: "Search apps, commands, settings…"
                        color: Theme.subtext
                        font: input.font
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            LauncherPanel.close();
                        } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                            LauncherPanel.toggle("grid");
                        } else if (event.key === Qt.Key_Down) {
                            root.selected = Math.min(root.results.length - 1, root.selected + 1);
                        } else if (event.key === Qt.Key_Up) {
                            root.selected = Math.max(0, root.selected - 1);
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            root.runRow(root.results[root.selected]);
                        } else {
                            return;
                        }
                        event.accepted = true;
                    }
                }
            }

            ListView {
                id: list
                anchors.top: field.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 6
                anchors.rightMargin: 6 + body.inset
                height: contentHeight
                interactive: false
                model: root.results

                delegate: ResultRow {
                    required property int index
                    required property var modelData
                    row: modelData
                    width: list.width
                    selected: index === root.selected
                    onHovered: root.selected = index
                    onClicked: root.runRow(row)
                }
            }
        }
    }
}
