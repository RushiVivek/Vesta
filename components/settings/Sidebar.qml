import QtQuick
import qs.core
import "../../services/lib/keynav.js" as K

// The list of pages down the left. `entries` is [{ id, name, icon, shown }];
// the ones not shown are left out. Once Tab reaches it, ↑ and ↓ open the
// page above or below; Wallpaper (which closes the window) waits for Enter.
Column {
    id: root

    property var entries: []
    property string current
    signal picked(string id)

    readonly property var shown: entries.filter(e => e.shown)
    // The entry ↑ and ↓ have reached: the open page, or Wallpaper.
    property int cursor: -1
    onActiveFocusChanged: {
        if (activeFocus)
            cursor = shown.findIndex(e => e.id === current);
    }

    spacing: 2
    activeFocusOnTab: true

    Keys.onPressed: event => {
        // Keys.onPressed lets every key through unless told: mark the ones
        // used here.
        event.accepted = true;
        if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
            cursor = K.step(shown.length, cursor, event.key === Qt.Key_Down ? 1 : -1);
            if (cursor >= 0 && shown[cursor].id !== "wallpaper")
                picked(shown[cursor].id);
        } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && cursor >= 0) {
            picked(shown[cursor].id);
        } else {
            event.accepted = false;
        }
    }

    Repeater {
        model: root.shown

        ModeFrame {
            role: "control"
            id: entry
            active: chosen
            textColor: chosen ? Theme.onAccent : Theme.text
            borderWidth: 0
            required property var modelData
            required property int index
            readonly property bool chosen: modelData.id === root.current
            width: root.width
            height: 34
            radius: Theme.radius - 3
            color: chosen ? Theme.accent : mouse.containsMouse ? Theme.surface : "transparent"

            Text {
                id: glyph
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: entry.modelData.icon
                color: entry.chosen ? entry.foreground : entry.muted
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            Text {
                anchors.left: glyph.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 6
                // The full height, text centred in it: a name shrunk to fit
                // stays in the middle of the row.
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                verticalAlignment: Text.AlignVCenter
                // A mode's bolder capitals can run wider than the sidebar.
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 10
                text: entry.modelData.name
                color: entry.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                font.capitalization: entry.capitalization
                font.weight: entry.strong ? Font.ExtraBold : Font.Normal
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.picked(entry.modelData.id)
            }
            FocusRing {
                on: root.activeFocus && entry.index === root.cursor
                anchors.margins: -2
                radius: entry.radius + 2
            }
        }
    }
}
