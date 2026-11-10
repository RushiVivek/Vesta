import QtQuick
import qs.core
import qs.services

// One saved notification in the history panel. Click runs its action (if
// the app is still around to receive it); × removes it from history.
Item {
    id: root

    required property var modelData
    width: card.width
    height: card.implicitHeight

    Card {
        id: card
        entry: root.modelData
        showAge: true
        headerInset: 16
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: Notifs.invoke(root.modelData.key)
    }

    // Remove from the history: a proper target, not a tiny ×.
    Rectangle {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 4
        width: 28
        height: 28
        radius: 14 * Theme.corners
        color: remove.containsMouse ? Qt.rgba(0, 0, 0, 0.12) : "transparent"

        Text {
            anchors.centerIn: parent
            text: String.fromCodePoint(0xF0156) // close
            // The colours that read on the card (dark on a white bubble).
            color: remove.containsMouse ? card.foreground : card.muted
            font.family: Theme.iconFont
            font.pixelSize: 20
        }

        MouseArea {
            id: remove
            anchors.fill: parent
            anchors.margins: -4
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Notifs.removeFromHistory(root.modelData.key)
        }
    }
}
