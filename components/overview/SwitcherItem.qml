import QtQuick
import Quickshell
import qs.core

// One window in the Alt+Tab row: its picture (WindowTile, which falls back
// to the app icon), and the icon and title under it. The picked one is
// highlighted. A click is reported; AltTab decides what it means.
Item {
    id: root

    // A Windows.list entry.
    property var window
    property bool selected: false
    // A live picture, or stills `poll` ms apart (see WindowTile).
    property bool live: false
    property int poll: 0
    // The picture's box; the window's shape is fitted inside it.
    property real thumbW: 240
    property real thumbH: 150

    signal clicked()

    readonly property int pad: 10
    width: thumbW + pad * 2
    height: thumbH + pad * 3 + 20

    Rectangle {
        anchors.fill: parent
        radius: Theme.radius
        color: root.selected ? Theme.overlay : "transparent"
        border.width: root.selected ? 2 : 0
        border.color: Theme.accent
    }

    WindowTile {
        // The window's own shape, as large as fits the box.
        readonly property real aspect: (root.window?.w ?? 0) > 0 && (root.window?.h ?? 0) > 0 ? root.window.w / root.window.h : root.thumbW / root.thumbH
        width: Math.min(root.thumbW, root.thumbH * aspect)
        height: width / aspect
        x: root.pad + (root.thumbW - width) / 2
        y: root.pad + (root.thumbH - height) / 2
        window: root.window
        live: root.live
        poll: root.poll
        onClicked: root.clicked()
    }

    Row {
        x: root.pad
        y: root.pad * 2 + root.thumbH
        width: root.thumbW
        height: 20
        spacing: 6

        Image {
            id: icon
            width: 20
            height: 20
            sourceSize.width: 40
            sourceSize.height: 40
            source: {
                const c = root.window?.appClass ?? "";
                const entry = c !== "" ? DesktopEntries.heuristicLookup(c) : null;
                return Quickshell.iconPath(entry?.icon ?? c.toLowerCase(), "application-x-executable");
            }
        }

        Text {
            width: parent.width - icon.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: root.window?.title || root.window?.appClass || ""
            elide: Text.ElideRight
            color: root.selected ? Theme.text : Theme.subtext
            font.family: Theme.fontFamily
            font.pixelSize: 13
        }
    }
}
