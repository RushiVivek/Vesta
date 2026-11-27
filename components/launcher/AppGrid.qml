import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/launcher.js" as L

// The app grid (drawn in LauncherWindow): every app as an icon over a dimmed
// desktop, most recently used first, never-used ones after A-Z. Apps only,
// also when typing: typing filters. Arrows move, Enter or a click launches,
// right-click shows the app's actions, Esc closes, Tab goes to the spotlight.
Item {
    id: root

    required property AppList appList
    property bool shown: false

    readonly property string query: LauncherPanel.query
    readonly property var results: query.trim() === ""
        ? L.gridOrder(appList.apps, LaunchHistory.record)
        : L.rank(appList.apps, query, LaunchHistory.record)

    // Every opening starts at the most recent app, scrolled to the top.
    function focusInput() {
        menu.entry = null;
        grid.currentIndex = 0;
        grid.positionViewAtBeginning();
        input.forceActiveFocus();
    }

    function launch(index: int) {
        const r = results[index];
        if (!r)
            return;
        Apps.launch(r.entry);
        LauncherPanel.close();
    }

    onQueryChanged: grid.currentIndex = 0
    onShownChanged: if (!shown)
        menu.entry = null

    ModeSurface {
        anchors.fill: parent
        kind: "appgrid"
        shown: root.shown
        reason: LauncherPanel.formReason
        body: content

        ModeFrame {
            role: "scrim"
            radius: 0
            borderWidth: 0
            width: root.width
            height: root.height
            color: Qt.rgba(0, 0, 0, 0.6)

            // A click on the dim closes the menu, or else the launcher.
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (menu.entry !== null)
                        menu.entry = null;
                    else
                        LauncherPanel.close();
                }
            }

            // The search field and the grid as one piece, for the mode's
            // choreography to move (its `body`); draws nothing itself.
            Item {
                id: content
                width: root.width
                height: root.height

                ModeFrame {
                    id: field
                    role: "panel"
                    x: Math.round((parent.width - width) / 2)
                    y: 64
                    width: 420
                    height: 42
                    radius: height / 2
                    color: Theme.base
                    borderWidth: 1
                    borderColor: Theme.overlay

                    Text {
                        id: glass
                        anchors.left: parent.left
                        anchors.leftMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: String.fromCodePoint(0xF0349)
                        color: Theme.subtext
                        font.family: Theme.iconFont
                        font.pixelSize: 17
                    }
                    TextInput {
                        id: input
                        anchors.left: glass.right
                        anchors.leftMargin: 10
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: LauncherPanel.query
                        onTextEdited: LauncherPanel.query = text
                        color: Theme.text
                        selectionColor: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(15)
                        activeFocusOnTab: false

                        Text {
                            visible: input.text === ""
                            text: "Search apps…"
                            color: Theme.subtext
                            font: input.font
                        }

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Escape) {
                                if (menu.entry !== null)
                                    menu.entry = null;
                                else
                                    LauncherPanel.close();
                            } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                                LauncherPanel.toggle("spotlight");
                            } else if (event.key === Qt.Key_Left) {
                                grid.moveCurrentIndexLeft();
                            } else if (event.key === Qt.Key_Right) {
                                grid.moveCurrentIndexRight();
                            } else if (event.key === Qt.Key_Up) {
                                grid.moveCurrentIndexUp();
                            } else if (event.key === Qt.Key_Down) {
                                grid.moveCurrentIndexDown();
                            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                root.launch(grid.currentIndex);
                            } else {
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                }

                GridView {
                    id: grid

                    readonly property int columns: Math.max(1, Math.min(8, Math.floor((root.width - 160) / cellWidth)))

                    x: Math.round((parent.width - width) / 2)
                    anchors.top: field.bottom
                    anchors.topMargin: 40
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 40
                    width: columns * cellWidth
                    cellWidth: 124
                    cellHeight: 124
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: root.results
                    currentIndex: 0
                    highlightFollowsCurrentItem: true

                    delegate: Item {
                        id: cell

                        required property var modelData
                        required property int index
                        readonly property bool current: GridView.isCurrentItem

                        width: grid.cellWidth
                        height: grid.cellHeight

                        ModeFrame {
                            role: "control"
                            id: cellBox
                            textColor: "white"
                            active: cell.current
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: Theme.radius
                            color: cell.current || mouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent"
                            borderWidth: cell.current ? 2 : 0
                            borderColor: Theme.accent
                        }
                        Image {
                            id: icon
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: 18
                            width: 56
                            height: 56
                            sourceSize.width: 112
                            sourceSize.height: 112
                            source: Quickshell.iconPath(cell.modelData.entry.icon, "application-x-executable")
                        }
                        Text {
                            anchors.top: icon.bottom
                            anchors.topMargin: 8
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 16
                            horizontalAlignment: Text.AlignHCenter
                            text: cell.modelData.name
                            elide: Text.ElideRight
                            // What reads on the cell's box (white on Normal's).
                            color: cellBox.foreground
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(12)
                            font.capitalization: cellBox.capitalization
                            font.weight: cellBox.strong ? Font.ExtraBold : Font.Normal
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouseEvent => {
                                grid.currentIndex = cell.index;
                                if (mouseEvent.button === Qt.RightButton) {
                                    const entry = cell.modelData.entry;
                                    if (entry.actions.length === 0) {
                                        menu.entry = null;
                                        return;
                                    }
                                    // Entry first: the menu's height comes from its actions.
                                    menu.entry = entry;
                                    const p = cell.mapToItem(menu.parent, mouseEvent.x, mouseEvent.y);
                                    menu.x = Math.min(p.x, menu.parent.width - menu.width - 8);
                                    menu.y = Math.min(p.y, menu.parent.height - menu.height - 8);
                                } else {
                                    menu.entry = null;
                                    root.launch(cell.index);
                                }
                            }
                        }
                    }
                }
            }

            ActionsMenu {
                id: menu
                onDone: entry = null
            }
        }
    }
}
