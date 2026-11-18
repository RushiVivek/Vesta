import QtQuick
import qs.core
import "../lib/visit.js" as V

// He drops out of the bar (or the top edge) upside down, swaying, until the
// top of his web stub sticks to it.
SpriteMove {
    duration: 900

    function pose(c, t) {
        const role = V.loopFrame(c.roles?.hang, t - c.t0);
        const from = V.hiddenY(c, role);
        return V.pose(c, role, from + (c.topInset - from) * V.easeOut((t - c.t0) / duration));
    }
}
