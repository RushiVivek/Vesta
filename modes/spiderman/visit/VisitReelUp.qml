import QtQuick
import qs.core
import "../lib/visit.js" as V

// He reels back up into the bar and is gone. From wherever he is: a
// workspace switch mid-visit sends him up early (Visitor.leave).
SpriteMove {
    duration: 700

    function pose(c, t) {
        const role = V.loopFrame(c.roles?.hang, t - c.t0);
        const from = c.start?.y ?? c.topInset;
        return V.pose(c, role, from + (V.hiddenY(c, role) - from) * V.easeIn((t - c.t0) / duration));
    }
}
