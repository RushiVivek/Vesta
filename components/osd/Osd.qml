import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/icons.js" as Icons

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
    visible: shown || linger.running
    anchors.bottom: true
    margins.bottom: 80
    implicitWidth: 300
    implicitHeight: 52
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    color: "transparent"
    // An empty region: clicks go to whatever is underneath.
    mask: Region {}

    Timer {
        id: hide
        interval: 1500
        onTriggered: {
            root.shown = false;
            linger.restart();
        }
    }
    // Keeps the window up while the mode's hide animation plays.
    Timer {
        id: linger
        interval: 250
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
        anchors.fill: parent
        kind: "popup"
        shown: root.shown

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Theme.base
            border.width: 1
            border.color: Theme.overlay

            Row {
                anchors.fill: parent
                anchors.leftMargin: 18
                anchors.rightMargin: 18
                spacing: 12

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.icon
                    color: Theme.accent
                    font.family: Theme.iconFont
                    font.pixelSize: 20
                }

                // A level bar for volume/brightness, otherwise just the text.
                Rectangle {
                    visible: root.value >= 0
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 32 - 12 - 12 - levelText.width
                    height: 6
                    radius: 3
                    color: Theme.surface

                    Rectangle {
                        width: parent.width * Math.min(1, Math.max(0, root.value))
                        height: parent.height
                        radius: parent.radius
                        color: Theme.accent
                    }
                }

                Text {
                    id: levelText
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.value >= 0 ? 44 : parent.width - 32 - 12
                    horizontalAlignment: root.value >= 0 ? Text.AlignRight : Text.AlignLeft
                    text: root.label
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    elide: Text.ElideRight
                }
            }
        }
    }
}
