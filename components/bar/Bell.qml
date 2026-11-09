import QtQuick
import qs.core
import qs.services

// Opens the notification history. A dot means something arrived since it
// was last opened; a crossed-out bell means do-not-disturb is on.
//
// Only built when the notifications component is installed: merely reading
// Notifs starts Vesta's notification server, which a bar-only install must
// not do (it would take over from whatever notification daemon you use).
Loader {
    active: Registry.components.indexOf("notifications") !== -1

    sourceComponent: Item {
        implicitWidth: glyph.implicitWidth
        implicitHeight: glyph.implicitHeight

        Glyph {
            id: glyph
            text: String.fromCodePoint(Notifs.dnd ? 0xF009B : 0xF009A) // bell-off : bell
            color: Notifs.historyOpen ? BarColors.emphasis : BarColors.foreground
        }

        Rectangle {
            visible: Notifs.unread > 0
            width: 7
            height: 7
            radius: 3.5
            color: BarColors.emphasis
            anchors.right: glyph.right
            anchors.top: glyph.top
            anchors.topMargin: 2
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: Notifs.toggleHistory()
        }
    }
}
