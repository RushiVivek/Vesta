import QtQuick
import qs.core
import "../../services/lib/icons.js" as Icons

// One network. A secured network you haven't joined opens a password field
// under it; the list (WifiList) owns what's typed there.
Column {
    id: root

    property var net
    property bool expanded: false
    property string draft
    property bool failed: false
    signal activated
    signal draftEdited(string text)
    signal submitted
    signal forgotten

    readonly property bool busy: root.net.ref.stateChanging

    Rectangle {
        width: parent.width
        height: 38
        radius: Theme.radius - 3
        color: root.net.connected || mouse.containsMouse ? Theme.surface : "transparent"

        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: root.net.connected ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: root.activated()
        }

        Text {
            id: glyph
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: Icons.network("wifi", root.net.strength)
            color: root.net.connected ? Theme.accent : Theme.text
            font.family: Theme.iconFont
            font.pixelSize: 16
        }

        Text {
            anchors.left: glyph.right
            anchors.leftMargin: 10
            anchors.right: status.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: root.net.name
            // Anyone can broadcast a network name: never read it as markup.
            textFormat: Text.PlainText
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            elide: Text.ElideRight
        }

        Row {
            id: status
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.busy ? "Connecting…" : root.net.connected ? "Connected" : root.net.known ? "Saved" : ""
                visible: text !== ""
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: 11
            }
            // Its own click area, above the row's.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.net.known && !root.busy
                text: "Forget"
                color: forget.containsMouse ? Theme.urgent : Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: 11

                MouseArea {
                    id: forget
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.forgotten()
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.net.secure && !root.net.known
                text: String.fromCodePoint(0xF033E) // lock
                color: Theme.subtext
                font.family: Theme.iconFont
                font.pixelSize: 13
            }
        }
    }

    // The password field, for a new secured network.
    Item {
        visible: root.expanded
        width: parent.width
        height: visible ? 34 + (root.failed ? 18 : 0) + 6 : 0

        Rectangle {
            id: box
            x: 34
            y: 4
            width: parent.width - 34 - join.width - 8
            height: 30
            radius: Theme.radius - 4
            color: "transparent"
            border.width: 1.5
            border.color: root.failed ? Theme.urgent : Theme.accent

            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                clip: true
                text: root.draft
                onTextEdited: root.draftEdited(text)
                onAccepted: root.submitted()
                // Typing goes straight in when the row opens, and a row
                // rebuilt by a scan takes the focus back.
                Component.onCompleted: if (root.expanded) forceActiveFocus()
                Connections {
                    target: root
                    function onExpandedChanged() {
                        if (root.expanded)
                            field.forceActiveFocus();
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: field.text === ""
                    text: "Password"
                    color: Theme.subtext
                    font: field.font
                }
            }
        }

        Rectangle {
            id: join
            anchors.right: parent.right
            y: 4
            width: 52
            height: 30
            radius: Theme.radius - 4
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: "Join"
                color: Theme.onAccent
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.submitted()
            }
        }

        Text {
            x: 34
            y: 38
            visible: root.failed
            text: "Couldn't connect: wrong password? Try again."
            color: Theme.urgent
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }
}
