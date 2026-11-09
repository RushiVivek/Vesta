import QtQuick
import qs.core
import "../../../core/lib/sprites.js" as Sp
import "../lib/swing.js" as Sw

// He swings under the seam as the workspace slides in, reeling in so the arc
// rises, until halfway through the slide.
SpriteMove {
    function end(c) {
        return Math.max(c.tSlide + c.slide / 2, c.t0 + 120);
    }

    function pose(c, t) {
        const st = c.start;
        const hand0 = st ? { x: st.x, y: st.y } : { x: c.w / 2, y: c.h / 2 };
        const p0 = Sw.pendulumStart(hand0, { x: c.seam(c.t0), y: c.anchorY });
        const v = Math.min(1, (t - c.t0) / (end(c) - c.t0));
        const a = { x: c.seam(t), y: c.anchorY };
        const hang = c.roles?.swing ?? [];
        const m = c.metric(hang[0] ?? "");
        const p = Sw.pendulum(p0, a, v, c.ground - (m.h - m.hy) * c.scale);
        const word = st?.thwipAt >= 0 ? { text: "THWIP!", x: st.word?.x ?? p.x, y: st.word?.y ?? p.y, t: (t - st.thwipAt) / 280 } : null;
        return {
            role: c.rotate ? (hang[0] ?? "") : Sp.frameAt(hang, v),
            by: "hand", x: p.x, y: p.y,
            angle: c.rotate ? -p.angle * 0.8 : 0, alpha: 1,
            strip: { from: { x: p.x, y: p.y }, to: a, alpha: 1 },
            splat: c.tip ? { name: c.tip, x: a.x, y: a.y } : null,
            word: word, thwipAt: st?.thwipAt ?? -1
        };
    }
}
