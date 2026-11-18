import QtQuick
import qs.core
import "../lib/visit.js" as V

// He hangs and sways.
SpriteMove {
    duration: 2500

    function pose(c, t) {
        return V.pose(c, V.loopFrame(c.roles?.hang, t - c.t0), c.topInset);
    }
}
