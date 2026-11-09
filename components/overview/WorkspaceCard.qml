import QtQuick
import Quickshell.Hyprland
import qs.core
import qs.services
import "../../services/lib/overview.js" as O

// One workspace drawn at card size: its wallpaper and its windows where
// Hyprland put them, scaled down. An empty one shows only its number. It
// reports clicks and drags; the view decides what they do.
Item {
    id: root

    property int workspace
    // The monitor whose workspace this is (its name), and its size.
    property string monitor
    property real monitorWidth: 1
    property real monitorHeight: 1
    property bool selected: false
    // A window is being dragged over it.
    property bool dropTarget: false
    // The workspace showing: its windows on screen are live pictures, the
    // rest (and every window of a hidden one) fresh stills `poll` ms apart.
    property bool live: false
    property int poll: 0
    // The wallpaper's URL ("" for none).
    property string wallpaper
    // A window not to draw here (the one being dragged, or just dropped
    // elsewhere and not moved yet).
    property string hiddenAddress
    // The picked window (ringed), "" for none.
    property string pickedAddress
    // Pictures of windows just moved here: { address: url } (WindowStills).
    property var stills: ({})

    signal clicked()
    signal tileClicked(string address)
    signal tileDragStarted(Item tile, point scenePos)
    signal tileDragMoved(point scenePos)
    signal tileDragEnded(string address, point scenePos)

    // This workspace's windows.
    readonly property var windows: Windows.list.filter(w => w.workspace === root.workspace && w.monitor === root.monitor)
    readonly property bool empty: windows.length === 0
    // The stretch shown: the monitor, widened to take in tiled windows off
    // it (the scrolling layout's columns left and right of the screen), so
    // every column is seen as one strip. Floating ones don't widen it; one
    // hanging off the screen is cut at the card's edge.
    readonly property var span: O.cardSpan(windows.filter(w => !w.floating), monitorWidth)
    readonly property real scaling: width / span.span
    // The windows' band, centred when a wide strip leaves room above and below.
    readonly property real band: (height - monitorHeight * scaling) / 2
    // Bumped by Windows once a move has re-laid this workspace out.
    readonly property int recapture: Windows.recaptures[workspace] ?? 0

    clip: true

    Rectangle {
        anchors.fill: parent
        color: Theme.base
    }

    // At card size, shared by every card (same source and size).
    Image {
        anchors.fill: parent
        source: root.wallpaper
        sourceSize.width: root.width
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
    }

    // The card itself: a click on it (not on a window) goes there.
    MouseArea {
        anchors.fill: parent
        onClicked: root.clicked()
    }

    // The tile drawing a window here, null if none.
    function tileFor(address: string): Item {
        for (let i = 0; i < slots.count; i++) {
            const s = slots.itemAt(i);
            if (s && s.item && s.window?.address === address)
                return s.item;
        }
        return null;
    }

    // The window drawn at a point (card coordinates), the topmost if they
    // overlap; "" for none.
    function windowAt(p: point): string {
        let best = null;
        for (let i = 0; i < slots.count; i++) {
            const s = slots.itemAt(i);
            if (s && s.item && p.x >= s.x && p.x < s.x + s.width && p.y >= s.y && p.y < s.y + s.height && (!best || s.z > best.z))
                best = s;
        }
        return best?.window?.address ?? "";
    }

    // One slot per window Hyprland knows, filled only for the windows on this
    // workspace. Keyed to Hyprland's own list, so a window coming or going
    // never rebuilds the others (a rebuilt picture starts blank).
    Repeater {
        id: slots
        model: Hyprland.toplevels

        Loader {
            id: slot
            required property var modelData
            readonly property var window: Windows.list.find(w => w.toplevel === modelData) ?? null
            active: window !== null && window.workspace === root.workspace && window.monitor === root.monitor
            // The one its layout shows on top, then most recently used, as
            // close to Hyprland's stacking as the list gets. The picked one
            // above all: in monocle every window shares one rect, and
            // stepping the pick has to show which one it is.
            z: !window ? 0 : window.address === root.pickedAddress ? 2000 : 1000 - O.stackRank(window, Windows.order)
            x: ((window?.x ?? 0) - root.span.x0) * root.scaling
            y: root.band + (window?.y ?? 0) * root.scaling
            width: (window?.w ?? 0) * root.scaling
            height: (window?.h ?? 0) * root.scaling

            sourceComponent: WindowTile {
                id: tile
                window: slot.window
                // On screen: not hidden by its layout (monocle), and not a
                // scrolling column off the monitor.
                live: root.live && (slot.window?.shown ?? false) && slot.window.x + slot.window.w > 0 && slot.window.x < root.monitorWidth
                poll: root.poll
                recapture: root.recapture
                still: root.stills[slot.window?.address ?? ""] ?? ""
                picked: slot.window?.address === root.pickedAddress
                opacity: slot.window?.address === root.hiddenAddress ? 0 : 1
                onClicked: root.tileClicked(slot.window.address)
                onDragStarted: pos => root.tileDragStarted(tile, pos)
                onDragMoved: pos => root.tileDragMoved(pos)
                onDragEnded: pos => root.tileDragEnded(slot.window?.address ?? "", pos)
            }
        }
    }

    Text {
        visible: root.empty
        anchors.centerIn: parent
        text: root.workspace
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(Math.max(16, root.height * 0.18))
        font.weight: Font.DemiBold
        style: Text.Outline
        styleColor: Qt.rgba(0, 0, 0, 0.35)
    }

    // A dragged window would land here.
    Rectangle {
        anchors.fill: parent
        color: Theme.accent
        opacity: root.dropTarget ? 0.18 : 0
    }

    ModeFrame {
        role: "card"
        active: root.selected || root.dropTarget
        radius: 0
        anchors.fill: parent
        color: "transparent"
        borderWidth: root.selected || root.dropTarget ? 3 : 1
        borderColor: root.selected || root.dropTarget ? Theme.accent : Qt.rgba(1, 1, 1, 0.12)
    }
}
