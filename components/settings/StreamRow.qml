import QtQuick
import Quickshell.Services.Pipewire
import qs.services

// One app playing or recording: its own volume and mute.
SliderRow {
    id: root

    required property PwNode node

    label: Audio.label(node)
    icon: String.fromCodePoint(node.audio.muted ? 0xF0581 : (Audio.isPlayback(node) ? 0xF057E : 0xF036C))
    value: node.audio.volume
    muted: node.audio.muted
    onMoved: v => Audio.setNodeVolume(node, v)
    onMuteClicked: Audio.toggleNodeMute(node)
}
