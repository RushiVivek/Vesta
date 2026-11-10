import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A clicked bubble: its web stretches, snaps back up out of sight, and the
// bubble flies off its edge of the screen, turning. He goes with an urgent
// one, still clinging.
SpriteMove {
    duration: 420

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const f = Tt.flick(v, c.side, c.w);
        // Clicked while still arriving: it eases in from where it was.
        const from = Tt.startTarget(c.start, 0);
        const k = 1 - Tt.ease(v / 0.35);
        const target = { dx: f.dx + from.dx * k, dy: f.dy + from.dy * k, angle: f.angle, px: c.rest.w / 2, py: c.rest.h / 2 };
        const top = Tt.strandTop(c.rest), end = Tt.strandEnd(c.rest, target);
        let line;
        if (f.stretch >= 0) {
            line = { from: top, to: end, alpha: 1 };
        } else {
            // Snapped: the loose end whips back up to the top.
            const back = Math.min(1, (v - 0.35) / 0.2);
            line = { from: top, to: { x: end.x + (top.x - end.x) * back, y: end.y * (1 - back) }, alpha: 1 - back };
        }
        const st = c.start;
        const clinging = st && st.role !== "";
        return {
            role: clinging ? st.role : "", by: "hand",
            x: clinging ? st.x + f.dx : 0, y: clinging ? st.y + f.dy : 0,
            angle: clinging ? f.angle : 0, alpha: 1, face: st?.face ?? 1,
            lines: line.alpha > 0 ? [line] : [], splats: [], word: null, target: target
        };
    }
}
