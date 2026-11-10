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
        const from = Tt.startDy(c.start, Tt.hiddenDy(c.rest));
        const target = { dx: 0, dy: from * (1 - Tt.bounce(v)), angle: 0, px: 0, py: 0 };
        const y = c.rest.y + target.dy;
        return {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: [
                { from: { x: 0, y: c.topInset }, to: { x: c.rest.x, y: y }, alpha: 1 },
                { from: { x: c.w, y: c.topInset }, to: { x: c.rest.x + c.rest.w, y: y }, alpha: 1 }
            ],
            splats: [], cobwebs: [], word: null, target: target
        };
    }
}
