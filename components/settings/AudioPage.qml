import QtQuick
import Quickshell.Services.Pipewire
import qs.core
import qs.services

// Audio: the default output and input (choice, volume, mute), then every app
// playing or recording with its own volume.
Page {
    id: root

    title: "Audio"

    // Stream volumes are only reported while tracked: only while shown.
    Component.onCompleted: Audio.trackStreams = true
    Component.onDestruction: Audio.trackStreams = false

    function choices(nodes) {
        return nodes.map(n => ({ id: n.name, name: Audio.label(n) }));
    }

    Section {
        title: "Output"
    }
    ChoiceRow {
        label: "Device"
        model: root.choices(Audio.outputs)
        current: Audio.sink?.name ?? ""
        onPicked: id => Audio.setDefault(Audio.outputs.find(n => n.name === id))
    }
    SliderRow {
        label: "Volume"
        icon: String.fromCodePoint(Audio.muted ? 0xF0581 : 0xF057E)
        value: Audio.volume
        muted: Audio.muted
        onMoved: v => Audio.setVolume(v)
        onMuteClicked: Audio.toggleMute()
    }

    Section {
        title: "Input"
    }
    ChoiceRow {
        label: "Device"
        model: root.choices(Audio.inputs)
        current: Audio.source?.name ?? ""
        onPicked: id => Audio.setDefault(Audio.inputs.find(n => n.name === id))
    }
    SliderRow {
        label: "Volume"
        icon: String.fromCodePoint(Audio.micMuted ? 0xF036D : 0xF036C)
        value: Audio.source?.audio?.volume ?? 0
        muted: Audio.micMuted
        onMoved: v => Audio.setMicVolume(v)
        onMuteClicked: Audio.toggleMicMute()
    }

    Section {
        title: "Apps"
    }
    Text {
        visible: Audio.streams.length === 0
        text: "Nothing is playing or recording."
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
    }
    Repeater {
        model: Audio.streams

        StreamRow {
            required property var modelData
            node: modelData
        }
    }
}
