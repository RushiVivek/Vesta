import QtQuick
import qs.core
import "../../../core/lib/sprites.js" as Sp

// He lands, holds it a moment, and disappears.
SpriteMove {
    duration: 500

    function pose(c, t) {
        const u = t - c.t0;
        const x = c.start?.x ?? c.w / 2;
        return {
            role: Sp.frameAt(c.roles?.land ?? [], u / 300),
            by: "feet", x: x, y: c.ground, angle: 0,
            alpha: Math.max(0, Math.min(1, 1 - (u - 300) / 200)),
            strip: null, splat: null, word: null
        };
    }
}
