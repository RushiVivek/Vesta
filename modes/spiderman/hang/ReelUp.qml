import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// The web reels the panel up and out of sight. `peek`: with him, his hand
// pops down from the top edge and yanks it (Yank). Someone clinging to it
// (an urgent bubble's Spider-Man) goes up with it.
SpriteMove {
    property bool peek: false
    duration: 260

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const from = Tt.startDy(c.start, 0);
        const to = Tt.hiddenDy(c.rest);
        const target = { dx: c.start?.target?.dx ?? 0, dy: from + (to - from) * v * v, angle: 0, px: 0, py: 0 };
        const top = Tt.strandTop(c.rest);
        let role = "", handY = 0;
        if (peek && c.figure) {
            role = c.roles?.cling ?? c.roles?.swing?.[0] ?? "";
            // Hanging upside down from above: only his arm shows, coming in
            // then going back up as the panel leaves.
            handY = 34 * c.scale * Math.min(1, v / 0.2) * (v > 0.8 ? (1 - v) / 0.2 : 1);
        }
        const st = c.start;
        if (!peek && st && st.role) {
            return {
                role: st.role, by: st.by ?? "hand", x: st.x, y: st.y + target.dy - from, angle: st.angle ?? 0, alpha: 1, face: st.face ?? 1,
                lines: [{ from: top, to: Tt.strandEnd(c.rest, target), alpha: 1 }],
                splats: [], word: null, target: target
            };
        }
        return {
            role: role, by: "hand", x: top.x, y: handY, angle: Math.PI, alpha: 1, face: 1,
            lines: [{ from: { x: top.x, y: Math.max(0, handY) }, to: Tt.strandEnd(c.rest, target), alpha: 1 }],
            splats: [], word: null, target: target
        };
    }
}
