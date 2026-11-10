import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// A full-screen panel (the system monitor) falls into place; he falls in
// with it, in front of it.
SpriteMove {
    duration: 350

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / duration);
        const b = c.body;
        const from = Tt.startDy(c.start, -(b.y + b.h + 20));
        const target = { dx: 0, dy: from * (1 - Tt.bounce(v)), angle: 0, px: 0, py: 0 };
        const role = c.figure ? (c.roles?.fall ?? c.roles?.flip?.[0] ?? "") : "";
        return {
            role: role, by: "feet", x: b.x + b.w / 2, y: b.y + target.dy + b.h * 0.55, angle: 0, alpha: 1, face: 1,
            lines: [], splats: [], cobwebs: [], word: null, target: target
        };
    }
}
