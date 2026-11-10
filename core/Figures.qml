pragma Singleton

import QtQuick
import Quickshell

// The active mode's built sprite figures (ModeDef.figures), for every
// surface that draws them: the workspace switch (SwitchStage), panel and
// popup animations (SpriteChoreography) and Settings -> Look. One reader for
// all, following the Figure settings.
Singleton {
    readonly property string dir: source.dir
    readonly property var meta: source.meta
    readonly property var index: source.index
    readonly property var pick: source.pick

    // Picks up figures built while the shell runs (see SpriteSource).
    function refresh() {
        source.refresh();
    }

    SpriteSource {
        id: source
        figures: Mode.resolved("figures") ?? ""
    }
}
