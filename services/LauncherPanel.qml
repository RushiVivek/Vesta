pragma Singleton

import QtQuick
import Quickshell
import "lib/launcher.js" as L

// Which launcher form is open ("" closed, "spotlight", "grid") and the text
// typed into it, which both forms share. Lives in services so anything can
// open it; it starts nothing by itself.
Singleton {
    id: root

    property string view: ""
    property string query: ""

    // Same key closes, the other key switches form (keeping the text).
    function toggle(asked: string) {
        // Same click-outside guard as PowerPanel: the key that opened it
        // arrives just after the grab cleared.
        if (view === "" && Date.now() - closedAt < 300)
            return;
        const next = L.nextView(view, asked);
        if (next === "") {
            close();
            return;
        }
        if (view === "")
            query = "";
        view = next;
    }

    function close() {
        if (view === "")
            return;
        view = "";
        closedAt = Date.now();
    }

    property real closedAt: 0
}
