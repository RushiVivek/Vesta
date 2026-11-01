import QtQuick

// The last picture of each window moved while a view is open, by address.
// A moved window's tile is rebuilt in its new card, and a fresh picture of
// a window on a hidden workspace never gets a frame (Hyprland stops drawing
// it), so the new tile shows this still until a real frame arrives.
QtObject {
    id: root

    // { address: url }; replaced whole, so bindings see the change.
    property var urls: ({})
    // The grab results: a grab's url only lives as long as its result.
    property var results: ({})
    // Callbacks still waiting for their grab.
    property var waiting: []

    // Takes `item`'s picture, then calls `done` (also when no picture can
    // be taken, and at the latest after 200 ms, so a move never hangs on it).
    function grab(item: Item, address: string, done: var) {
        let called = false;
        const finish = () => {
            if (called)
                return;
            called = true;
            if (done)
                done();
        };
        const ok = item !== null && item.grabToImage(r => {
            root.results[address] = r;
            const next = Object.assign({}, root.urls);
            next[address] = r.url;
            root.urls = next;
            finish();
        });
        if (!ok) {
            finish();
            return;
        }
        waiting.push(finish);
        late.restart();
    }

    function clear() {
        urls = {};
        results = {};
    }

    property Timer late: Timer {
        interval: 200
        onTriggered: {
            const fs = root.waiting;
            root.waiting = [];
            fs.forEach(f => f());
        }
    }
}
