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

    Text {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 6
        text: "×"
        // The colours that read on the card (dark on a white bubble).
        color: remove.containsMouse ? card.foreground : card.muted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(16)

        MouseArea {
            id: remove
            anchors.fill: parent
            anchors.margins: -6
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Notifs.removeFromHistory(root.modelData.key)
        }
    }
}
