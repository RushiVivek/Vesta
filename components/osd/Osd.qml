import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons
import "../../core/lib/place.js" as Place

// The popup for volume, mic, brightness, lock keys and media keys, bottom
// center on the monitor you're using. One popup: a held key keeps updating
// it instead of stacking new ones. Never takes clicks.
PanelWindow {
    id: root

    // What it's showing: "volume", "mic", "brightness", "caps", "num" or "media".
    property string kind: ""
    property string mediaAction: ""
    property bool shown: false

    function show(what: string) {
        kind = what;
        shown = true;
        hide.restart();
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: linger.active
    // The whole screen (a mode may draw around the popup: a web holding it);
    // the popup sits bottom centre.
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    readonly property var place: Place.rect(width, height, { bottom: true, mb: 80, w: 380, h: 64 })
    WlrLayershell.namespace: "vesta-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    // An empty region: clicks go to whatever is underneath.
    mask: Region {}

    Timer {
        id: hide
        interval: 1500
        onTriggered: root.shown = false
    }
    // Keeps the window up while the mode's hide animation plays.
    Linger {
        id: linger
        when: root.shown
    }

    // Everything shown is bound to the live values, so it updates as the
    // system catches up (volume applies a moment after the call).
    readonly property string icon: {
        switch (kind) {
        case "volume": return Icons.volume(Audio.volume, Audio.muted);
        case "mic": return Icons.mic(Audio.micMuted);
        case "brightness": return Icons.brightness(Brightness.level);
        case "caps": return String.fromCodePoint(0xF0632); // keyboard caps
        case "num": return String.fromCodePoint(0xF03A0);  // numeric
        case "media": return Icons.media(mediaAction, Media.playing);
        }
        return "";
    }
    readonly property string label: {
        switch (kind) {
        case "volume": return Audio.muted ? "Muted" : Math.round(Audio.volume * 100) + "%";
        case "mic": return Audio.micMuted ? "Microphone off" : "Microphone on";
        case "brightness": return Math.round(Math.max(0, Brightness.level) * 100) + "%";
        case "caps": return LockKeys.capsLock ? "Caps Lock on" : "Caps Lock off";
        case "num": return LockKeys.numLock ? "Num Lock on" : "Num Lock off";
        case "media": return Media.artist !== "" ? Media.title + " — " + Media.artist : (Media.title || "No player");
        }
        return "";
    }
    // 0..1 for a bar, or -1 for none.
    readonly property real value: kind === "volume" ? (Audio.muted ? 0 : Audio.volume)
        : kind === "brightness" ? Brightness.level : -1

    ModeSurface {
        x: root.place.x
        y: root.place.y
        width: root.place.w
        height: root.place.h
        kind: "osd"
        shown: root.shown

        ModeFrame {
            id: pill
            role: "osd"
            anchors.fill: parent
            radius: height / 2
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay

            readonly property int edge: 24
            readonly property bool level: root.value >= 0

            Text {
                id: icon
                anchors.left: parent.left
                anchors.leftMargin: pill.edge
                anchors.verticalCenter: parent.verticalCenter
                // A fixed box: glyph widths differ, and the rest lines up to it.
                width: 34
                horizontalAlignment: Text.AlignHCenter
                text: root.icon
                color: Theme.accent
                font.family: Theme.iconFont
                font.pixelSize: 30
            }

            // Volume / brightness: icon, a bar filling the middle, the
            // number at the right edge.
            Text {
                id: number
                visible: pill.level
                anchors.right: parent.right
                anchors.rightMargin: pill.edge
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(52, implicitWidth)
                horizontalAlignment: Text.AlignRight
                text: root.label
                // May be a track title, which the file chose.
                textFormat: Text.PlainText
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(20)
                font.weight: Font.DemiBold
            }

            Rectangle {
                visible: pill.level
                anchors.left: icon.right
                anchors.right: number.left
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                height: 8
                radius: Theme.corner(4)
                color: Theme.surface

                Rectangle {
                    width: parent.width * Math.min(1, Math.max(0, root.value))
                    height: parent.height
                    radius: parent.radius
                    color: Theme.accent
                }
            }

            // Everything else: the text centred between the icon and the edge.
            Text {
                visible: !pill.level
                anchors.left: icon.right
                anchors.right: parent.right
                anchors.leftMargin: 12
                anchors.rightMargin: pill.edge
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.label
                // May be a track title, which the file chose.
                textFormat: Text.PlainText
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(18)
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }
}
