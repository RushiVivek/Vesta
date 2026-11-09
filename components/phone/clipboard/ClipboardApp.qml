import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/clipboard.js" as Cl

// The Clipboard app: what you've copied, newest first. Typing filters
// (the box at the top shows what you typed). Click an item to paste it
// where you were; Enter only copies it, so you paste yourself. ↑/↓ pick,
// Delete removes the picked item, Clear all (tapped twice) empties it.
Item {
    id: root

    property string query: ""
    property int pick: 0
    readonly property var shown: Cl.filter(Clipboard.items, query)
    readonly property var picked: shown.length > 0 ? shown[Math.min(pick, shown.length - 1)] : null
    property bool confirmClear: false

    readonly property string keyHints: "Click paste · Enter copy · ↑↓ pick · Del remove"

    Component.onCompleted: Clipboard.refresh()
    onQueryChanged: pick = 0

    function handleKey(event: var): bool {
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            pick = Math.max(0, Math.min(shown.length - 1, pick + (event.key === Qt.Key_Down ? 1 : -1)));
            list.positionViewAtIndex(pick, ListView.Contain);
            return true;
        }
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (picked)
                Clipboard.copyAndLeave(picked.id);
            return true;
        }
        if (event.key === Qt.Key_Delete) {
            if (picked)
                Clipboard.remove(picked);
            return true;
        }
        if (event.key === Qt.Key_Backspace) {
            query = query.slice(0, -1);
            return true;
        }
        if (event.text.length === 1 && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
            query += event.text;
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
    }

    Field {
        id: filter
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        width: undefined
        text: root.query
        placeholder: "Type to filter"
        input.readOnly: true
        input.activeFocusOnPress: false
    }

    Text {
        anchors.centerIn: parent
        visible: root.shown.length === 0
        text: Clipboard.items.length === 0 ? "Clipboard is empty" : "Nothing matches"
        color: Qt.rgba(1, 1, 1, 0.6)
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(15)
    }

    ListView {
        id: list
        anchors.top: filter.bottom
        anchors.bottom: clear.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        clip: true
        spacing: 8
        model: root.shown

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            height: Math.max(48, content.height + 20)
            radius: 14
            color: tap.containsMouse || index === root.pick ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.1)

            Item {
                id: content
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 14
                anchors.rightMargin: 40
                anchors.verticalCenter: parent.verticalCenter
                height: row.modelData.image ? picture.height + 22 : words.height

                Text {
                    id: words
                    width: parent.width
                    visible: !row.modelData.image
                    text: row.modelData.text
                    textFormat: Text.PlainText
                    wrapMode: Text.WrapAnywhere
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    color: "white"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(13)
                }
                Image {
                    id: picture
                    visible: !!row.modelData.image
                    width: parent.width
                    height: row.modelData.image ? Math.min(120, width * row.modelData.image.h / Math.max(1, row.modelData.image.w)) : 0
                    fillMode: Image.PreserveAspectFit
                    horizontalAlignment: Image.AlignLeft
                    asynchronous: true
                    sourceSize.width: 400
                    source: row.modelData.image ? Clipboard.thumb(row.modelData) : ""
                }
                Text {
                    anchors.top: picture.bottom
                    anchors.topMargin: 4
                    visible: !!row.modelData.image
                    text: row.modelData.image ? row.modelData.image.type + " · " + row.modelData.image.w + "×" + row.modelData.image.h : ""
                    color: Qt.rgba(1, 1, 1, 0.6)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(11)
                }
            }

            MouseArea {
                id: tap
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Clipboard.paste(row.modelData.id)
            }

            // Remove, shown on hover.
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                visible: tap.containsMouse || remove.containsMouse
                text: String.fromCodePoint(0xF0156) // close
                color: remove.containsMouse ? Theme.urgent : Qt.rgba(1, 1, 1, 0.6)
                font.family: Theme.iconFont
                font.pixelSize: 18

                MouseArea {
                    id: remove
                    anchors.fill: parent
                    anchors.margins: -6
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Clipboard.remove(row.modelData)
                }
            }
        }
    }

    PillButton {
        id: clear
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 16
        anchors.horizontalCenter: parent.horizontalCenter
        visible: Clipboard.items.length > 0
        danger: root.confirmClear
        text: root.confirmClear ? "Tap again to clear everything" : "Clear all"
        onClicked: {
            if (root.confirmClear) {
                root.confirmClear = false;
                Clipboard.clear();
            } else {
                root.confirmClear = true;
                unconfirm.restart();
            }
        }
    }

    Timer {
        id: unconfirm
        interval: 3000
        onTriggered: root.confirmClear = false
    }
}
