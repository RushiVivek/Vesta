import QtQuick
import qs.core
import "../../../core/lib/sprites.js" as Sp
import "../lib/swing.js" as Sw

// He runs in along the bottom of the screen toward the side he's going.
SpriteMove {
    duration: 300

    function pose(c, t) {
        const u = Math.min(1, (t - c.t0) / duration);
        const run = c.roles?.run ?? [];
        const i = run.length > 0 ? Math.floor((t - c.t0) / 55) % run.length : 0;
        return {
            role: run[i] ?? "", by: "feet",
            x: Sw.runX(c.dir, c.w, u), y: c.ground,
            angle: 0, alpha: Math.min(1, (t - c.t0) / 60),
            strip: null, splat: null, word: null
        };
    }
}
