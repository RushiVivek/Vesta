import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// Closing a big panel: the left web (or cobweb) gives, the panel swings down
// on its right top corner, past hanging straight and back, then that one
// lets go too and it falls off the screen. Held by webs (Settings), it
// swings on the right one like a pendulum and the cut one hangs loose and
// fades. `cobwebs`: it was held by
// cobwebs (Cobwebbed), not by webs to the screen edges (Pinned).
SpriteMove {
    property bool cobwebs: false
    duration: 1000

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        // What swings is the part that hangs; it turns about its top right.
        const b = c.body;
        const px = b.x - c.rest.x + b.w, py = b.y - c.rest.y;
        const fall = c.h + Math.max(b.w, b.h);
        const s = Tt.swingOff(v, b.w, b.h, "right", fall);
        // Closed while still arriving: it eases in from where it was.
        const st = Tt.startTarget(c.start, 0);
        const k = 1 - Tt.ease(v / 0.3);
        const corner0 = { x: b.x + b.w, y: b.y };
        // The right one holds until it lets go; the left one gives at once.
        const hold = v < 0.68 ? 1 : Math.max(0, 1 - (v - 0.68) / 0.06);
        let lines = [], webs = [], dx = 0, dy = 0;
        if (cobwebs) {
            // Stuck by cobwebs: it turns about its corner, which stays put.
            const snap = Math.max(0, 1 - v / 0.08);
            webs = [{ x: b.x, y: b.y, corner: "tl", t: snap }, { x: corner0.x + st.dx * k, y: corner0.y + s.dy + st.dy * k, corner: "tr", t: hold }]
                .filter(w => w.t > 0);
        } else {
            // On a web from the screen's edge: the corner swings under it
            // like a pendulum, the web swinging with it.
            const anchor = { x: c.w, y: c.topInset };
            const len = Math.hypot(corner0.x - anchor.x, corner0.y - anchor.y);
            const phi0 = Math.atan2(corner0.x - anchor.x, corner0.y - anchor.y);
            const at = Tt.pendulum(v, anchor, len, phi0);
            dx = at.x - corner0.x;
            dy = at.y - corner0.y;
            if (hold > 0)
                lines.push({ from: anchor, to: { x: at.x + st.dx * k, y: at.y + s.dy + st.dy * k }, alpha: hold });
            // The cut one hangs loose from its anchor and fades away.
            const cut = { x: 0, y: c.topInset };
            const fade = 1 - Tt.ease((v - 0.1) / 0.7);
            if (fade > 0)
                lines.push({ from: cut, to: Tt.dangle(v, cut, { x: b.x, y: b.y }), alpha: fade });
        }
        const target = { dx: dx + st.dx * k, dy: dy + s.dy + st.dy * k, angle: s.angle + st.angle * k, px: px, py: py };
        return {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: lines, splats: [], cobwebs: webs, word: null, target: target
        };
    }
}
