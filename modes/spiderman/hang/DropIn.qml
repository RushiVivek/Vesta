import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// He drops in from the top, above where the panel will hang, and webs it
// (it's still out of sight above the screen). The panel waits for him: this
// is the windup. Without him, or reopened while leaving (it carries on from
// where it is), it takes no time.
SpriteMove {
    function end(c) {
        return c.t0 + (c.figure && !c.start ? 300 : 0);
    }

    function pose(c, t) {
        const v = Tt.ease((t - c.t0) / 300);
        const x = c.rest.x + c.rest.w / 2;
        // Falling: slow at first, faster as he goes.
        const y = (c.rest.y + c.rest.h * 0.6) * v * v;
        const role = c.figure ? (c.roles?.fall ?? c.roles?.flip?.[0] ?? "") : "";
        const m = c.metric(role);
        const hand = { x: x, y: y - m.h * c.scale * 0.9 };
        return {
            role: role, by: "feet", x: x, y: y, angle: 0, alpha: 1, face: 1,
            // At the end of his fall he webs the panel above him.
            lines: c.figure && v > 0.8 ? [{ from: hand, to: { x: x, y: 0 }, alpha: 1 }] : [],
            splats: [], word: null,
            target: Tt.startTarget(c.start, Tt.hiddenDy(c.rest))
        };
    }
}
