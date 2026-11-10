import QtQuick
import qs.core
import "../lib/tether.js" as Tt

// An urgent bubble: Spider-Man lands on its side (the side toward the middle
// of the screen) and clings there while it's up. Its last pose is held. For
// any other bubble it takes no time and adds nothing.
SpriteMove {
    function end(c) {
        return c.t0 + (c.urgent && c.figure ? 250 : 0);
    }

    function pose(c, t) {
        const target = { dx: 0, dy: 0, angle: 0, px: 0, py: 0 };
        const p = {
            role: "", by: "hand", x: 0, y: 0, angle: 0, alpha: 1, face: 1,
            lines: [{ from: Tt.strandTop(c.rest), to: Tt.strandEnd(c.rest, target), alpha: 1 }],
            splats: [], word: null, target: target
        };
        if (!(c.urgent && c.figure))
            return p;
        const v = Tt.ease((t - c.t0) / 250);
        p.role = c.roles?.cling ?? c.roles?.swing?.[0] ?? "";
        // Hands on the bubble's top corner, facing it; he lands from below.
        p.x = c.side < 0 ? c.rest.x : c.rest.x + c.rest.w;
        p.y = c.rest.y + 10 + 40 * (1 - v) * (1 - v);
        p.face = -c.side;
        p.alpha = v;
        return p;
    }
}
