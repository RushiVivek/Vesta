import QtQuick
import qs.core
import "../lib/visit.js" as V
import "../../../core/lib/sprites.js" as Sp

// His eyes go wide and he waves (once, over 1.2 s), then hangs a moment more.
SpriteMove {
    duration: 2200
    readonly property real waveMs: 1200

    function pose(c, t) {
        const local = t - c.t0;
        const wave = c.roles?.wave ?? [];
        const role = local < waveMs && wave.length > 0
            ? Sp.frameAt(wave, local / waveMs)
            : V.loopFrame(c.roles?.hang, local - waveMs);
        return V.pose(c, role, c.topInset);
    }
}
