import QtQuick
import qs.core
import "../../../core/lib/sprites.js" as Sp
import "../lib/swing.js" as Sw

// He lets go: the web snaps back to the seam and its splat dissolves; he
// flies on, tumbling, and comes down as the switch ends.
SpriteMove {
    function end(c) {
        return Math.max(c.tSlide + c.slide, c.t0 + 220);
    }

    function landX(c) {
        return c.w / 2 + c.dir * c.w * 0.06;
    }

    function pullBack(c, t, rel, back) {
        if (back >= 1)
            return null;
        const from = Sw.otherHand(rel, c.dir, c.scale);
        const to = Sw.tetherPoint(c.carry ? c.carry() : null, c.seam(t), c.dir, c.w, from);
        return to ? { from: { x: from.x + (to.x - from.x) * back, y: from.y + (to.y - from.y) * back }, to: to, alpha: 1 - back } : null;
    }

    function pose(c, t) {
        const rel = c.start ? { x: c.start.x, y: c.start.y } : { x: c.w / 2, y: c.h / 2 };
        const flip = c.roles?.flip ?? [];
        const frameAt = tt => flip.length > 0 ? flip[Math.floor((tt - c.t0) / 70) % flip.length] : "";
        // Aimed so the frame showing as he comes down ends with its bottom on
        // the ground: Land then carries on from there without a jump.
        const tEnd = end(c);
        const m = c.metric(frameAt(tEnd));
        const T = (tEnd - c.t0) / 1000, dt = (t - c.t0) / 1000;
        const p = Sw.flight(rel, landX(c), c.ground - (m.h - m.hy) * c.scale, T, dt, 2400 * c.h / 540);
        const a = { x: c.seam(t), y: c.anchorY };
        const back = Math.min(1, (t - c.t0) / 160);
        const ends = c.tipEnd ?? [];
        const i = Math.floor((t - c.t0) / 40);
        return {
            role: frameAt(Math.min(t, tEnd)),
            by: "hand", x: p.x, y: p.y, angle: 0, alpha: 1,
            // The web snaps back to the seam; the pull web lets go too,
            // snapping onto the window.
            lines: [back < 1 ? { from: { x: rel.x + (a.x - rel.x) * back, y: rel.y + (a.y - rel.y) * back }, to: a, alpha: 1 - back } : null,
                pullBack(c, t, rel, back)].filter(l => l !== null),
            splats: i < ends.length ? [{ name: ends[i], x: a.x, y: a.y }] : [],
            word: null
        };
    }
}
