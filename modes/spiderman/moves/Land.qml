import QtQuick
import qs.core
import "../../../core/lib/sprites.js" as Sp

// He lands, holds it a moment, and disappears.
SpriteMove {
    duration: 500

    function pose(c, t) {
        const u = t - c.t0;
        // Feet under the middle of the frame he came down in (that frame was
        // placed by its raised hand, mirrored going left).
        const st = c.start;
        const m = st ? c.metric(st.role) : null;
        const x = !st ? c.w / 2 : st.by === "hand" ? st.x + c.dir * (m.w / 2 - m.hx) * c.scale : st.x;
        return {
            role: Sp.frameAt(c.roles?.land ?? [], u / 300),
            by: "feet", x: x, y: c.ground, angle: 0,
            alpha: Math.max(0, Math.min(1, 1 - (u - 300) / 200)),
            strip: null, splat: null, word: null
        };
    }
}
