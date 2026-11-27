import QtQuick
import qs.core

// He jumps and fires a web at the top of the incoming workspace's edge
// (THWIP!). Quick (a chained press): he fires from wherever he is, no word.
// Every shot thwips, without the 1.5 s gap, so back-to-back switches each
// get theirs.
SpriteMove {
    property bool quick: false
    duration: quick ? 60 : 70

    // His raised hand to fire from.
    function handOf(c) {
        const st = c.start;
        if (st && st.by === "hand")
            return { x: st.x, y: st.y };
        if (st && st.by === "feet")
            return { x: st.x, y: st.y - c.metric(c.roles?.shoot ?? "").h * c.scale * 0.9 };
        if (quick)
            // A switch Vesta didn't start: he's already in mid-air.
            return { x: c.w / 2 - c.dir * c.w * 0.1, y: c.h * 0.45 };
        return { x: c.w / 2 - c.dir * c.w * 0.04, y: c.ground - c.metric(c.roles?.shoot ?? "").h * c.scale * 0.9 };
    }

    function pose(c, t) {
        const hand = handOf(c);
        const v = Math.min(1, (t - c.t0) / duration);
        const a = { x: c.seam(t), y: c.anchorY };
        const tip = { x: hand.x + (a.x - hand.x) * v, y: hand.y + (a.y - hand.y) * v };
        const role = quick ? (c.roles?.swing?.[0] ?? "") : (c.roles?.shoot ?? "");
        return {
            role: role, by: "hand", x: hand.x, y: hand.y, angle: 0, alpha: 1,
            lines: [{ from: hand, to: tip, alpha: 1 }],
            splats: v >= 1 && c.tip ? [{ name: c.tip, x: a.x, y: a.y }] : [],
            sound: { name: "thwip", at: c.t0, cooldownMs: 0 },
            word: quick ? null : { text: "THWIP!", x: hand.x + c.dir * 70 * c.h / 540, y: hand.y - 50 * c.h / 540, t: (t - c.t0) / 280, at: c.t0 },
            thwipAt: quick ? -1 : c.t0
        };
    }
}
