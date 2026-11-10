import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A notification bubble is shot down on a web from the top of the screen
// and bounces into place.
SpriteMove {
    duration: 380

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const from = Tt.startDy(c.start, Tt.hiddenDy(c.rest));
        const target = { dx: 0, dy: from * (1 - Tt.bounce(v)), angle: 0, px: 0, py: 0 };
        return {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: [{ from: Tt.strandTop(c.rest), to: Tt.strandEnd(c.rest, target), alpha: 1 }],
            splats: [], word: null, target: target
        };
    }
}
