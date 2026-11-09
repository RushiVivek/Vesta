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

    ModeFrame {
        role: "control"
        id: row
        active: root.net.connected
        borderWidth: 0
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
            color: root.net.connected ? row.emphasis : row.foreground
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
            color: row.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            elide: Text.ElideRight
            font.capitalization: row.capitalization
            font.weight: row.strong ? Font.ExtraBold : Font.Normal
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
                color: row.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)
                font.capitalization: row.capitalization
                font.weight: row.strong ? Font.ExtraBold : Font.Normal
            }
            // Its own click area, above the row's.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.net.known && !root.busy
                text: "Forget"
                color: forget.containsMouse ? Theme.urgent : row.muted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(11)

                MouseArea {
                    id: forget
                    anchors.fill: parent
                    anchors.margins: -4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.forgotten()
                }
                font.capitalization: row.capitalization
                font.weight: row.strong ? Font.ExtraBold : Font.Normal
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.net.secure && !root.net.known
                text: String.fromCodePoint(0xF033E) // lock
                color: row.muted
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

        ModeFrame {
            id: box
            role: "control"
            x: 34
            y: 4
            width: parent.width - 34 - join.width - 8
            height: 30
            radius: Theme.radius - 4
            color: "transparent"
            borderWidth: 1.5
            borderColor: root.failed ? Theme.urgent : Theme.accent

            TextInput {
                id: field
                anchors.fill: parent
                anchors.leftMargin: 9
                anchors.rightMargin: 9
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: box.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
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
                    color: box.muted
                    font: field.font
                }
            }
        }

        ModeFrame {
            id: join
            role: "control"
            active: true
            textColor: Theme.onAccent
            borderWidth: 0
            anchors.right: parent.right
            y: 4
            width: 52
            height: 30
            radius: Theme.radius - 4
            color: Theme.accent

            Text {
                anchors.centerIn: parent
                text: "Join"
                // Normal: onAccent on the accent fill.
                color: join.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(12)
                font.weight: join.strong ? Font.ExtraBold : Font.DemiBold
                font.capitalization: join.capitalization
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
            font.pixelSize: Theme.body(11)
        }
    }
}
