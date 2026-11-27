pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import "lib/sounds.js" as S

// Plays the current mode's named sounds (ModeDef.sounds) with pw-play,
// from Paths.dataDir/sounds/<mode>/. Silent when the mode has no such
// sound, the file is missing, Settings.modeSounds is off, the output is
// muted, or another sound played within the last `cooldownMs` (default
// 1.5 s; the swing passes 0 so back-to-back switches each sound).
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    property real last: 0

    function play(name, cooldownMs): void {
        const fileName = (Mode.resolved("sounds") ?? {})[name];
        const file = fileName ? Paths.dataDir + "/sounds/" + Mode.current + "/" + fileName : "";
        const now = Date.now();
        const cmd = S.command({
            file: file,
            enabled: Settings.modeSounds,
            muted: root.sink?.audio?.muted ?? false,
            volume: Settings.modeSoundVolume,
            now: now,
            last: root.last,
            cooldownMs: cooldownMs ?? 1500
        });
        if (cmd.length === 0)
            return;
        root.last = now;
        Quickshell.execDetached(cmd);
    }

    // Pipewire only reports the sink's mute while something tracks it.
    PwObjectTracker {
        objects: [root.sink].filter(node => node)
    }
}
