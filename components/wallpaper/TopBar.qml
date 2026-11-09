import QtQuick
import qs.core

// The picker's top row: the profile switch, the source tabs, search, (for
// GitHub) the repo and folder choosers and refresh, and the gear. It only shows things and reports clicks; the window acts on them.
Row {
    id: root

    property string profile
    property bool profileOpen: false
    property string source: "folder"
    // The sources that can be picked; the others show dimmed.
    property var enabledSources: []
    // GitHub: the repo and folder shown, how many repos there are, whether the
    // repo has folders, which list is open, and a refresh under way.
    property string repoName
    property int repoCount: 0
    property string folderName
    property bool hasFolders: false
    property bool repoOpen: false
    property bool folderOpen: false
    property bool refreshing: false
    readonly property Item repoAnchor: repoButton
    readonly property Item folderAnchor: folderButton
    readonly property bool searching: field.activeFocus
    property alias query: field.text

    signal profileClicked
    signal sourcePicked(string id)
    signal searchRun(string text)
    // Esc in the search field: the window takes the keys back.
    signal searchLeft
    signal gearClicked
    signal repoClicked
    signal folderClicked
    signal refreshClicked

    readonly property var sources: [
        { id: "folder", label: "Folder", icon: String.fromCodePoint(0xF024B) },
        { id: "favourites", label: "Favourites", icon: String.fromCodePoint(0xF02D1) },
        { id: "wallhaven", label: "Wallhaven", icon: String.fromCodePoint(0xF059F) },
        { id: "github", label: "GitHub", icon: String.fromCodePoint(0xF02A4) }
    ]

    // A name cut to fit a button.
    function short(text: string, n: int): string {
        return text.length > n ? text.slice(0, n - 1) + "…" : text;
    }

    function focusSearch() {
        field.forceActiveFocus();
        field.selectAll();
    }

    function clearSearch() {
        field.text = "";
    }

    spacing: 10

    component Bar: ModeFrame {
        // Its own name: ModeFrame's default property is `content`.
        default property alias buttons: inner.data
        role: "panel"
        implicitWidth: inner.implicitWidth + 8
        implicitHeight: 42
        radius: height / 2
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.82)
        borderWidth: 1
        borderColor: Qt.rgba(1, 1, 1, 0.08)

        Row {
            id: inner
            anchors.centerIn: parent
            spacing: 2
        }
    }

    Bar {
        PillButton {
            id: profileButton
            icon: String.fromCodePoint(0xF0004)
            active: root.profileOpen
            label: root.profile + "  " + String.fromCodePoint(0x25BE)
            onClicked: root.profileClicked()
        }
    }

    Bar {
        Repeater {
            model: root.sources

            PillButton {
                required property var modelData
                icon: modelData.icon
                label: modelData.label
                active: root.source === modelData.id
                enabled: root.enabledSources.indexOf(modelData.id) >= 0
                onClicked: root.sourcePicked(modelData.id)
            }
        }
    }

    Bar {
        borderColor: field.activeFocus ? Theme.accent : Qt.rgba(1, 1, 1, 0.08)

        Item {
            width: 250
            height: 34

            Text {
                id: glass
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: String.fromCodePoint(0xF0349)
                color: field.activeFocus ? Theme.accent : Theme.subtext
                font.family: Theme.iconFont
                font.pixelSize: 17
            }

            TextInput {
                id: field
                anchors.left: glass.right
                anchors.leftMargin: 8
                anchors.right: key.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                color: Theme.text
                selectionColor: Theme.accent
                selectedTextColor: Theme.onAccent
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                Keys.onEscapePressed: root.searchLeft()
                Keys.onReturnPressed: root.searchRun(text)
                Keys.onEnterPressed: root.searchRun(text)
                // Tab and arrow keys that run off the text stay here; the
                // window's keys never see them while typing.
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab || event.key === Qt.Key_Up || event.key === Qt.Key_Down)
                        event.accepted = true;
                }

                Text {
                    visible: field.text === ""
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Search"
                    color: Theme.subtext
                    font: field.font
                }
            }

            // The key that gets here.
            Rectangle {
                id: key
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                width: 20
                height: 20
                radius: 5
                visible: !field.activeFocus
                color: "transparent"
                border.width: 1
                border.color: Qt.rgba(Theme.subtext.r, Theme.subtext.g, Theme.subtext.b, 0.5)

                Text {
                    anchors.centerIn: parent
                    text: "/"
                    color: Theme.subtext
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(11)
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.IBeamCursor
                // Clicks go to the field; this only gives it the focus.
                onPressed: mouse => {
                    field.forceActiveFocus();
                    mouse.accepted = false;
                }
            }
        }
    }

    // The GitHub source's choices, next to search.
    Bar {
        visible: root.source === "github"

        PillButton {
            id: repoButton
            visible: root.repoCount > 1
            icon: String.fromCodePoint(0xF02A4)
            active: root.repoOpen
            label: root.short(root.repoName, 26) + "  " + String.fromCodePoint(0x25BE)
            onClicked: root.repoClicked()
        }

        PillButton {
            id: folderButton
            visible: root.hasFolders
            icon: String.fromCodePoint(0xF024B)
            active: root.folderOpen
            label: root.short(root.folderName, 24) + "  " + String.fromCodePoint(0x25BE)
            onClicked: root.folderClicked()
        }

        PillButton {
            icon: String.fromCodePoint(0xF0450)
            label: root.refreshing ? "Listing..." : ""
            enabled: !root.refreshing && root.repoName !== ""
            onClicked: root.refreshClicked()
        }
    }

    Bar {
        PillButton {
            icon: String.fromCodePoint(0xF0493)
            onClicked: root.gearClicked()
        }
    }
}
