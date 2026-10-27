pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/wallpaper.js" as W

// Wallhaven search results for the picker, a page at a time. Nothing loads
// until the first search(); more() asks for the next page. The filters and
// API key come from wallpaper.json. A failed request leaves what's already
// listed alone and sets `error`; the next search clears it, and more() tries
// again after a few seconds.
Singleton {
    id: root

    // [{ id, url, thumb, name, resolution, size, remote, path, kind }]. `path`
    // is the thumbnail's address: it names the item in the picker like a
    // file's path does for a folder.
    property var items: []
    property bool loading: false
    // Short text for the user, "" when all is well.
    property string error: ""
    property string query: ""
    property double errorAt: 0
    // True once the first search has been asked for.
    property bool started: false
    // The active profile's filters and the key as they were at the last
    // search: they differ after a settings change or a profile switch.
    property string searchedKey: ""

    // Worked out when asked (a binding read from a change handler can still
    // hold the old value).
    function filtersKey(): string {
        return JSON.stringify([WallpaperSettings.s.wallhaven, WallpaperSettings.s.wallhavenApiKey]);
    }

    // True when the results are for other filters or another key.
    function stale(): bool {
        return started && filtersKey() !== searchedKey;
    }

    property int page: 0
    property int lastPage: 1
    // Wallhaven's seed for random sorting, kept so later pages agree.
    property string seed: ""

    // The request running (or waiting for the last one to stop).
    property var job: null
    property var pending: null

    // Page 1 of a new search; the list is cleared at once.
    function search(text: string) {
        started = true;
        searchedKey = filtersKey();
        query = text.trim();
        items = [];
        error = "";
        page = 0;
        lastPage = 1;
        seed = "";
        request({ query: query, page: 1 });
    }

    // The next page, if there is one and nothing is loading.
    function more() {
        if (!started || loading || page >= lastPage)
            return;
        // After a failed page, asking again waits a few seconds.
        if (error !== "") {
            if (Date.now() - errorAt < 4000)
                return;
            error = "";
        }
        request({ query: query, page: page + 1 });
    }

    function request(r: var) {
        loading = true;
        // An older request still running is stopped first; its exit starts this.
        if (job) {
            pending = r;
            fetcher.running = false;
            return;
        }
        launch(r);
    }

    function launch(r: var) {
        job = r;
        pending = null;
        const key = WallpaperSettings.s.wallhavenApiKey.trim();
        const url = W.wallhavenUrl(WallpaperSettings.s.wallhaven, key, r.query, r.page, seed);
        // The key goes to curl on stdin as an X-API-Key header, never on the
        // command line, where `ps` would show it.
        fetcher.command = ["curl", "-fsS", "--proto", "=https", "--proto-redir", "=https", "--max-time", "20"].concat(key !== "" ? ["-K", "-"] : [], ["--url", url]);
        fetcher.stdinEnabled = key !== "";
        fetcher.running = true;
        if (key !== "") {
            fetcher.write('header = "X-API-Key: ' + key.replace(/[\\"\n\r]/g, "") + '"\n');
            fetcher.stdinEnabled = false;
        }
    }

    // Names are plain file names and addresses https, or the item is dropped.
    function clean(list: var): var {
        const seen = {};
        for (const it of items)
            seen[it.id] = true;
        const out = [];
        for (const it of list) {
            const name = it.url.split("/").pop();
            // Addresses from the reply must be https (never a local file).
            if (!/^[\w.-]+$/.test(name) || seen[it.id] || !it.url.startsWith("https://") || !it.thumb.startsWith("https://"))
                continue;
            seen[it.id] = true;
            out.push(Object.assign({}, it, { name: name, path: it.thumb, kind: "image" }));
        }
        return out;
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            id: out
        }
        onExited: code => {
            const j = root.job;
            root.job = null;
            if (root.pending) {
                root.launch(root.pending);
                return;
            }
            root.loading = false;
            if (!j)
                return;
            if (code !== 0) {
                root.errorAt = Date.now();
                root.error = "Couldn't reach Wallhaven";
                console.warn("Wallhaven: curl exited " + code);
                return;
            }
            const r = W.parseWallhaven(out.text);
            if (r.error) {
                root.errorAt = Date.now();
                root.error = r.error === "bad-reply" ? "Wallhaven sent a reply that makes no sense" : "Wallhaven: " + r.error;
                console.warn("Wallhaven: " + r.error);
                return;
            }
            root.page = j.page;
            root.lastPage = r.lastPage;
            if (r.seed !== "")
                root.seed = r.seed;
            root.items = root.items.concat(root.clean(r.items));
        }
    }
}
