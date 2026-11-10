import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// Closing a big panel: the left web (or cobweb) snaps, the panel swings down
// on its right top corner, past hanging straight and back, then that one
// lets go too and it falls off the screen. `cobwebs`: it was held by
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
        const target = { dx: st.dx * k, dy: s.dy + st.dy * k, angle: s.angle + st.angle * k, px: px, py: py };
        const pivot = { x: b.x + b.w + target.dx, y: b.y + target.dy };
        // The right one holds until it lets go; the left one snaps at once.
        const hold = v < 0.68 ? 1 : Math.max(0, 1 - (v - 0.68) / 0.06);
        const snap = Math.max(0, 1 - v / 0.08);
        let lines = [], webs = [];
        if (cobwebs) {
            webs = [{ x: b.x, y: b.y, corner: "tl", t: snap }, { x: pivot.x, y: pivot.y, corner: "tr", t: hold }]
                .filter(w => w.t > 0);
        } else {
            if (snap > 0)
                lines.push({ from: { x: 0, y: c.topInset }, to: { x: b.x * snap, y: c.topInset + (b.y - c.topInset) * snap }, alpha: snap });
            if (hold > 0)
                lines.push({ from: { x: c.w, y: c.topInset }, to: pivot, alpha: hold });
        }
        return {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: lines, splats: [], cobwebs: webs, word: null, target: target
        };
    }
}
