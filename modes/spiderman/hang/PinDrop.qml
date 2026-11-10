import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A centred panel (Settings) drops in and bounces into place, held by two
// webs from its top corners to the left and right edges of the screen, just
// under the bar. Its last pose is held while it's open.
SpriteMove {
    duration: 600

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const st = Tt.startTarget(c.start, Tt.hiddenDy(c.rest));
        // Reopened while swinging off: it turns back upright as it settles.
        const k = 1 - Tt.ease(v / 0.5);
        const target = { dx: st.dx * k, dy: st.dy * (1 - Tt.bounce(v)), angle: st.angle * k, px: st.px, py: st.py };
        return {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: [
                { from: { x: 0, y: c.topInset }, to: Tt.turnPoint(c.rest, target, 0, 0), alpha: 1 },
                { from: { x: c.w, y: c.topInset }, to: Tt.turnPoint(c.rest, target, c.rest.w, 0), alpha: 1 }
            ],
            splats: [], cobwebs: [], word: null, target: target
        };
    }
}
