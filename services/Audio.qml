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

    // Audio nodes that are devices: what can be the default output / input.
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink)
    readonly property var inputs: Pipewire.nodes.values.filter(n => n.audio && !n.isStream && !n.isSink)
    // Apps playing, then apps recording.
    readonly property var streams: {
        const all = Pipewire.nodes.values.filter(n => n.audio && n.isStream);
        return all.filter(n => isPlayback(n)).concat(all.filter(n => !isPlayback(n)));
    }
    // The settings Audio page sets this while it is shown: stream volumes are
    // only reported while tracked, so nothing runs otherwise.
    property bool trackStreams: false

    function isPlayback(node: PwNode): bool {
        return (node.properties["media.class"] ?? "").includes("Output");
    }

    // What to call a node: the app's name for streams, else its description.
    function label(node: PwNode): string {
        return (node.isStream ? node.properties["application.name"] : "") || node.description || node.nickname || node.name;
    }

    // Make a device the default (Pipewire's choice may still differ).
    function setDefault(node: PwNode) {
        if (!node)
            return;
        if (node.isSink)
            Pipewire.preferredDefaultAudioSink = node;
        else
            Pipewire.preferredDefaultAudioSource = node;
    }

    function setNodeVolume(node: PwNode, v: real) {
        if (!node?.audio)
            return;
        node.audio.muted = false;
        node.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleNodeMute(node: PwNode) {
        if (node?.audio)
            node.audio.muted = !node.audio.muted;
    }

    function setVolume(v: real) {
        setNodeVolume(sink, v);
    }

    function setMicVolume(v: real) {
        setNodeVolume(source, v);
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
    PwObjectTracker {
        objects: root.trackStreams ? root.streams : []
    }
}
