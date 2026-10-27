pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// The GitHub wallpaper repos for the picker. Each repo's list is read from
// GitHub only when the user presses refresh, one request, and kept in
// <cache>/wallpaper/github/<owner>__<repo>.json: opening the picker, picking
// a repo or a folder never asks GitHub for anything (its API allows about 60
// requests an hour). Previews are made one image at a time from
// raw.githubusercontent.com (not API-limited): downloaded, shrunk to 512 px
// wide, the download deleted.
Singleton {
    id: root

    readonly property string rawPrefix: "https://raw.githubusercontent.com/"
    readonly property string listDir: Paths.cacheDir + "/wallpaper/github"
    readonly property string previewDir: Paths.cacheDir + "/wallpaper/previews"

    // ── repos and the chosen folder ──

    // [{ repo, folder }] from the settings, the first of each repo.
    readonly property var entries: {
        const seen = {};
        const out = [];
        for (const g of WallpaperSettings.s.githubRepos) {
            if (seen[g.repo])
                continue;
            seen[g.repo] = true;
            out.push(g);
        }
        return out;
    }
    // Compared as text so an unrelated settings write changes nothing.
    readonly property string entriesKey: JSON.stringify(entries)

    property string picked: ""
    readonly property string repo: entries.some(e => e.repo === picked) ? picked : entries.length > 0 ? entries[0].repo : ""
    // The chosen category: a folder of the list, "" for all.
    property string folder: ""
    // Typed in the search field: matches names and folders.
    property string query: ""

    // Cached lists by repo: { items, folders, truncated, fetched } (items shaped
    // for the picker), and the last error message by repo.
    property var lists: ({})
    property var errors: ({})
    // The repo being refreshed, "" when none is.
    property string refreshing: ""

    readonly property var list: lists[repo] ?? null
    readonly property string error: errors[repo] ?? ""
    readonly property var folders: list ? list.folders : []
    readonly property bool truncated: list ? list.truncated : false
    readonly property string shownFolder: folders.indexOf(folder) >= 0 ? folder : ""
    // What the picker lists: the chosen folder (the whole repo when none is
    // chosen), narrowed by what's searched for.
    readonly property var items: {
        if (!list)
            return [];
        const f = shownFolder;
        const inFolder = f === "" ? list.items : list.items.filter(it => it.folder === f || it.folder.indexOf(f + "/") === 0);
        return query.trim() !== "" ? W.filterByName(inFolder, query) : inFolder;
    }

    signal failed(string message)

    function pinOf(name: string): string {
        const e = entries.find(g => g.repo === name);
        return (e ? e.folder : "").replace(/^\/+|\/+$/g, "");
    }

    function cacheFile(name: string): string {
        return listDir + "/" + name.replace("/", "__") + ".json";
    }

    function pickRepo(name: string) {
        picked = name;
        folder = "";
    }

    // Another profile (or a settings change) without the chosen repo: back to
    // the first one, all folders.
    onEntriesKeyChanged: {
        if (picked !== "" && !entries.some(e => e.repo === picked)) {
            picked = "";
            folder = "";
        }
        lists = ({});
        load();
    }
    onRepoChanged: load()

    // The saved list of the chosen repo, if it's there and for the same pin.
    function load() {
        if (repo === "" || lists[repo])
            return;
        reader.path = "";
        reader.path = cacheFile(repo);
        try {
            const v = JSON.parse(reader.text());
            if (v && Array.isArray(v.items) && Array.isArray(v.folders) && v.pin === pinOf(repo))
                setList(repo, v);
        } catch (e) {
            // No cache yet, or an unreadable one: the user refreshes.
        }
    }

    // A parsed list into `lists`, its items shaped like the other sources'.
    function setList(name: string, v: var) {
        const items = [];
        for (const it of v.items) {
            if (typeof it.url !== "string" || typeof it.name !== "string" || it.name.startsWith("."))
                continue;
            items.push({
                path: it.url,
                url: it.url,
                name: it.name,
                folder: it.folder ?? "",
                size: 0,
                resolution: "",
                kind: W.isVideo(it.name) ? "video" : W.isAnimated(it.name) ? "animated" : "image",
                remote: "github"
            });
        }
        const next = Object.assign({}, lists);
        next[name] = { items: items, folders: v.folders, truncated: v.truncated === true, fetched: v.fetched ?? 0 };
        lists = next;
    }

    function setError(name: string, text: string) {
        const next = Object.assign({}, errors);
        next[name] = text;
        errors = next;
    }

    FileView {
        id: reader
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: writer
        printErrors: false
    }

    // ── refresh ──

    // One request for the whole repo. The token goes to curl on stdin, never
    // on the command line, where `ps` would show it.
    function refresh(name: string) {
        if (refreshing !== "" || !entries.some(e => e.repo === name))
            return;
        refreshing = name;
        setError(name, "");
        // Previews that failed get another go, the ones on screen now.
        gaveUp = ({});
        for (const url in wants)
            enqueue(url);
        const token = WallpaperSettings.s.githubToken.trim();
        console.log("GithubWallpapers: listing " + name);
        fetcher.command = ["curl", "-fsS", "--proto", "=https", "--proto-redir", "=https", "--max-time", "30", "-D", "/dev/stderr"].concat(token !== "" ? ["-K", "-"] : [], ["--url", W.githubTreeUrl(name)]);
        fetcher.stdinEnabled = token !== "";
        fetcher.running = true;
        if (token !== "") {
            fetcher.write('header = "Authorization: Bearer ' + token.replace(/[\\"\n\r]/g, "") + '"\n');
            fetcher.stdinEnabled = false;
        }
    }

    function message(kind: string, name: string): string {
        if (kind === "rate-limit")
            return "GitHub's hourly limit is used up — try later or add a token in settings";
        if (kind === "not-found")
            return "Repo not found: " + name;
        if (kind === "forbidden")
            return "No access to " + name;
        if (kind === "bad-token")
            return "GitHub didn't accept the token in settings";
        if (kind === "offline")
            return "Couldn't reach GitHub";
        return "GitHub sent something unexpected";
    }

    // What a failed curl means, from the status of the last reply in its
    // stderr: a 403 is the hourly limit only when GitHub says so.
    function failKind(m: string): string {
        let status = 0;
        const re = /^HTTP\/\S+ (\d{3})/gm;
        let x;
        while ((x = re.exec(m)) !== null)
            status = parseInt(x[1]);
        if (status === 0)
            status = parseInt((/returned error: (\d{3})/.exec(m) || [0, 0])[1]);
        const limited = /^x-ratelimit-remaining:\s*0\s*$/im.test(m) || /^retry-after:/im.test(m);
        if (status === 429 || (status === 403 && limited))
            return "rate-limit";
        if (status === 403)
            return "forbidden";
        if (status === 404)
            return "not-found";
        if (status === 401)
            return "bad-token";
        return "offline";
    }

    function fail(name: string, kind: string) {
        const text = message(kind, name);
        setError(name, text);
        if (name === repo)
            failed(text);
    }

    Process {
        id: fetcher
        stdout: StdioCollector {
            id: out
        }
        stderr: StdioCollector {
            id: err
        }
        onExited: code => {
            const name = root.refreshing;
            root.refreshing = "";
            if (name === "")
                return;
            if (code !== 0) {
                // curl -f hides the body: the status in its message tells.
                // (stderr holds the reply's headers too, from -D.)
                const m = err.text;
                console.warn("GithubWallpapers: curl exited " + code + " " + m.trim().split("\n").pop());
                root.fail(name, root.failKind(m));
                return;
            }
            const pin = root.pinOf(name);
            const r = W.parseGithubTree(out.text, pin, name);
            if (r.error) {
                root.fail(name, r.error);
                return;
            }
            const v = { pin: pin, fetched: Date.now(), items: r.items, folders: r.folders, truncated: r.truncated };
            root.setList(name, v);
            // Only a good listing is saved; a failed one leaves the old file.
            writer.path = root.cacheFile(name);
            writer.setText(JSON.stringify(v) + "\n");
        }
    }

    // ── previews ──

    // The preview files that exist (md5 of the url), known once the folder has
    // been listed; nothing is downloaded before that.
    property var made: ({})
    property bool indexed: false
    // How many pictures want each url, the urls waiting to be made, running.
    property var wants: ({})
    property var queue: []
    property var active: ({})
    // When each failed preview failed: not tried again for a minute, or
    // until the next refresh.
    property var gaveUp: ({})
    readonly property int retryAfter: 60000

    signal previewReady(string url)

    function previewPath(url: string): string {
        return previewDir + "/" + Qt.md5(url) + ".jpg";
    }

    // The preview file for an image's raw url, "" if there isn't one yet
    // (previewReady follows when it's made).
    function previewOf(url: string): string {
        return indexed && made[Qt.md5(url)] ? previewPath(url) : "";
    }

    // A picture that is on screen asks for its preview...
    function want(url: string) {
        wants[url] = (wants[url] ?? 0) + 1;
        enqueue(url);
    }

    // ...and lets go when it isn't: a download not started is forgotten.
    function drop(url: string) {
        const n = (wants[url] ?? 0) - 1;
        if (n > 0) {
            wants[url] = n;
            return;
        }
        delete wants[url];
        const i = queue.indexOf(url);
        if (i >= 0)
            queue.splice(i, 1);
    }

    function enqueue(url: string) {
        if (!indexed || made[Qt.md5(url)] || active[url] || queue.indexOf(url) >= 0)
            return;
        if (gaveUp[url] && Date.now() - gaveUp[url] < retryAfter)
            return;
        delete gaveUp[url];
        queue.push(url);
        pump();
    }

    // At most three at once.
    function pump() {
        while (queue.length > 0 && Object.keys(active).length < 3) {
            const url = queue.shift();
            active[url] = true;
            job.createObject(root, { url: url });
        }
    }

    // Download, shrink, delete the download. Whatever happens the download is
    // deleted, and the preview appears whole or not at all. The url comes
    // from GitHub's reply, so curl takes https only.
    Component {
        id: job

        Process {
            required property string url
            command: ["sh", "-c", 'dir=$1; src=$2; dst=$3\n'
                + 'tmp=$(mktemp "$dir/.dl.XXXXXX") || exit 1\n'
                + 'trap \'rm -f "$tmp" "$dst.part.jpg"\' EXIT HUP INT TERM\n'
                + 'curl -fsS --proto =https --proto-redir =https --max-time 60 -o "$tmp" --url "$src" || exit 1\n'
                + 'ffmpeg -nostdin -loglevel error -y -i "$tmp" -vf scale=512:-1 -frames:v 1 "$dst.part.jpg" || exit 1\n'
                + 'mv -f -- "$dst.part.jpg" "$dst"', "sh", root.previewDir, url, root.previewPath(url)]
            running: true
            onExited: code => {
                delete root.active[url];
                if (code === 0) {
                    root.made[Qt.md5(url)] = true;
                    root.previewReady(url);
                } else {
                    console.warn("GithubWallpapers: no preview for " + url + " (exit " + code + ")");
                    root.gaveUp[url] = Date.now();
                }
                root.pump();
                destroy();
            }
        }
    }

    // Looks at what's in the preview folder, and removes downloads a killed
    // shell left behind.
    Process {
        id: indexer
        command: ["sh", "-c", 'mkdir -p -- "$1" "$2" && rm -f -- "$1"/.dl.* "$1"/*.part.jpg && ls -1A -- "$1"', "sh", root.previewDir, root.listDir]
        stdout: StdioCollector {
            id: indexOut
        }
        onExited: code => {
            if (code !== 0) {
                console.warn("GithubWallpapers: can't use " + root.previewDir);
                return;
            }
            const found = {};
            for (const f of indexOut.text.split("\n")) {
                if (f.endsWith(".jpg"))
                    found[f.slice(0, -4)] = true;
            }
            root.made = found;
            root.indexed = true;
            // Pictures that asked before the folder was known.
            for (const url in root.wants) {
                if (found[Qt.md5(url)])
                    root.previewReady(url);
                else
                    root.enqueue(url);
            }
        }
    }

    Component.onCompleted: {
        indexer.running = true;
        load();
    }
}
