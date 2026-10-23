pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Volume of the default output (speakers/headphones), and whether the
// default input (microphone) is muted.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false

    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source?.audio?.muted ?? false

    function setVolume(v: real) {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMute() {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function toggleMicMute() {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    // Pipewire only reports a node's volume while something tracks it.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(node => node)
    }
}
