import QtQuick
import qs.core

// The picker's top row: the profile switch, the source tabs, search and the
// gear. It only shows things and reports clicks; the window acts on them.
Row {
    id: root

    property string profile
    property bool profileOpen: false
    property string source: "folder"
    // The sources that can be picked; the others show dimmed.
    property var enabledSources: []
    readonly property bool searching: field.activeFocus
    property alias query: field.text

    signal profileClicked
    signal sourcePicked(string id)
    signal searchRun(string text)
    // Esc in the search field: the window takes the keys back.
    signal searchLeft
    signal gearClicked

    readonly property var sources: [
        { id: "folder", label: "Folder", icon: String.fromCodePoint(0xF024B) },
        { id: "favourites", label: "Favourites", icon: String.fromCodePoint(0xF02D1) },
        { id: "wallhaven", label: "Wallhaven", icon: String.fromCodePoint(0xF059F) },
        { id: "github", label: "GitHub", icon: String.fromCodePoint(0xF02A4) }
    ]

    function focusSearch() {
        field.forceActiveFocus();
        field.selectAll();
    }

    spacing: 10

    component Bar: Rectangle {
        default property alias content: inner.data
        implicitWidth: inner.implicitWidth + 8
        implicitHeight: 42
        radius: height / 2
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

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
        border.color: field.activeFocus ? Theme.accent : Qt.rgba(1, 1, 1, 0.08)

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
                font.pixelSize: 13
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
                    font.pixelSize: 11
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

    Bar {
        PillButton {
            icon: String.fromCodePoint(0xF0493)
            onClicked: root.gearClicked()
        }
    }
}
