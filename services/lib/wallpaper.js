.pragma library

// The decisions behind the wallpaper picker (components/wallpaper/): settings
// cleanup, the set command, sorting, profiles and the Wallhaven / GitHub
// requests and replies. Pure, so they're tested on their own
// (tests/tst_wallpaper.qml).

const STYLES = ["flat", "cover", "arc", "deck", "slices"];
const SORTS = ["name", "newest", "colour"];
const FITS = ["fill", "fit", "stretch", "center"];
const SOURCES = ["folder", "favourites", "wallhaven", "github"];

const DEFAULTS = {
    profiles: [{ name: "Default", folder: "~/Pictures/wallpapers" }],
    activeProfile: "Default",
    style: "flat",
    miniStrip: true,
    sort: "name",
    wallpaperCommand: "awww img --resize {fit} -t none {}",
    defaultFit: "fill",
    closeOnSet: true,
    wallhavenApiKey: "",
    wallhaven: { categories: "111", purity: "100", sorting: "toplist", topRange: "1M", ratios: "", atleast: "" },
    githubRepos: [],
    githubToken: ""
};

function copyDefaults() {
    return JSON.parse(JSON.stringify(DEFAULTS));
}

function oneOf(v, list, def) {
    return list.indexOf(v) >= 0 ? v : def;
}

function str(v, def) {
    return typeof v === "string" ? v : def;
}

function bool(v, def) {
    return typeof v === "boolean" ? v : def;
}

// Every key valid or its default; never the input itself.
function normalize(raw) {
    const r = (raw && typeof raw === "object" && !Array.isArray(raw)) ? raw : {};
    const out = copyDefaults();

    const profiles = [];
    if (Array.isArray(r.profiles)) {
        for (const p of r.profiles) {
            if (!p || typeof p.name !== "string" || typeof p.folder !== "string")
                continue;
            if (p.name === "" || p.folder === "")
                continue;
            if (profiles.some(q => q.name === p.name))
                continue;
            profiles.push({ name: p.name, folder: p.folder });
        }
    }
    if (profiles.length > 0)
        out.profiles = profiles;
    out.activeProfile = out.profiles.some(p => p.name === r.activeProfile) ? r.activeProfile : out.profiles[0].name;

    out.style = oneOf(r.style, STYLES, DEFAULTS.style);
    out.miniStrip = bool(r.miniStrip, DEFAULTS.miniStrip);
    out.sort = oneOf(r.sort, SORTS, DEFAULTS.sort);
    out.wallpaperCommand = (typeof r.wallpaperCommand === "string" && r.wallpaperCommand.trim() !== "") ? r.wallpaperCommand : DEFAULTS.wallpaperCommand;
    out.defaultFit = oneOf(r.defaultFit, FITS, DEFAULTS.defaultFit);
    out.closeOnSet = bool(r.closeOnSet, DEFAULTS.closeOnSet);
    out.wallhavenApiKey = str(r.wallhavenApiKey, "");
    out.githubToken = str(r.githubToken, "");

    const w = (r.wallhaven && typeof r.wallhaven === "object") ? r.wallhaven : {};
    for (const k in DEFAULTS.wallhaven)
        out.wallhaven[k] = str(w[k], DEFAULTS.wallhaven[k]);

    if (Array.isArray(r.githubRepos)) {
        for (const g of r.githubRepos) {
            if (g && typeof g.repo === "string" && /^[\w.-]+\/[\w.-]+$/.test(g.repo))
                out.githubRepos.push({ repo: g.repo, folder: str(g.folder, "") });
        }
    }
    return out;
}

// "~/x" -> home + "/x".
function expandHome(path, home) {
    if (path === "~")
        return home;
    if (path.indexOf("~/") === 0)
        return home + path.slice(1);
    return path;
}

// What awww's --resize takes for each fit.
function fitArg(fit) {
    return { fill: "crop", fit: "fit", stretch: "stretch", center: "no" }[fit] || "crop";
}

function shellQuote(s) {
    return "'" + String(s).replace(/'/g, "'\\''") + "'";
}

// The `sh -c` string: {} is the quoted path, {fit} the awww fit argument.
// A template without {} gets the path appended.
function commandFor(template, path, fit) {
    const q = shellQuote(path);
    const f = fitArg(fit);
    if (template.indexOf("{}") < 0)
        return template.split("{fit}").join(f) + " " + q;
    // Split-join so `$` in the path isn't read as a replacement pattern.
    return template.split("{fit}").join(f).split("{}").join(q);
}

function ext(name) {
    const i = name.lastIndexOf(".");
    return i < 0 ? "" : name.slice(i + 1).toLowerCase();
}

function isVideo(name) {
    return ["mp4", "webm", "mkv", "mov", "m4v"].indexOf(ext(name)) >= 0;
}

function isAnimated(name) {
    return ext(name) === "gif";
}

// A file:// URL for an image source; each part encoded so #, ? and spaces
// stay part of the name. "" stays "" (no image).
function fileUrl(path) {
    if (!path)
        return "";
    return "file://" + path.split("/").map(encodeURIComponent).join("/");
}

function isWallpaper(name) {
    return isVideo(name) || isAnimated(name) || ["jpg", "jpeg", "png", "webp", "bmp"].indexOf(ext(name)) >= 0;
}

// A new array. Name is case-insensitive, newest has the latest mtime first,
// colour runs round the hue wheel with greys last, then unknown. Ties keep
// their order.
function sortItems(items, sort, hues) {
    const rank = it => {
        if (sort === "newest")
            return [0, -(it.mtime || 0)];
        if (sort === "colour") {
            const c = hues && hues[it.path];
            if (!c)
                return [2, 0];
            return c.s < 0.12 ? [1, 0] : [0, c.h];
        }
        return [0, 0];
    };
    return items.map((it, i) => ({ it: it, i: i, r: rank(it) })).sort((a, b) => {
        if (sort === "name") {
            const x = a.it.name.toLowerCase(), y = b.it.name.toLowerCase();
            if (x !== y)
                return x < y ? -1 : 1;
        } else {
            if (a.r[0] !== b.r[0])
                return a.r[0] - b.r[0];
            if (a.r[1] !== b.r[1])
                return a.r[1] - b.r[1];
        }
        return a.i - b.i;
    }).map(e => e.it);
}

// Hue 0-360 and saturation 0-1 of an RGB colour (0-255 channels).
function hueOf(r, g, b) {
    r /= 255; g /= 255; b /= 255;
    const max = Math.max(r, g, b), min = Math.min(r, g, b);
    const d = max - min;
    if (d === 0)
        return { h: 0, s: 0 };
    let h;
    if (max === r)
        h = ((g - b) / d) % 6;
    else if (max === g)
        h = (b - r) / d + 2;
    else
        h = (r - g) / d + 4;
    h *= 60;
    if (h < 0)
        h += 360;
    const l = (max + min) / 2;
    const s = d / (1 - Math.abs(2 * l - 1));
    return { h: h, s: s };
}

// ── profiles: each returns { list, error } (error "" when fine) ──
function addProfile(list, name, folder) {
    const n = String(name).trim();
    if (n === "" || String(folder).trim() === "")
        return { list: list, error: "empty" };
    if (list.some(p => p.name === n))
        return { list: list, error: "exists" };
    return { list: list.concat([{ name: n, folder: folder }]), error: "" };
}

function renameProfile(list, oldName, newName) {
    const n = String(newName).trim();
    if (n === "")
        return { list: list, error: "empty" };
    if (n !== oldName && list.some(p => p.name === n))
        return { list: list, error: "exists" };
    return { list: list.map(p => p.name === oldName ? { name: n, folder: p.folder } : p), error: "" };
}

function removeProfile(list, name) {
    if (list.length <= 1)
        return { list: list, error: "last" };
    return { list: list.filter(p => p.name !== name), error: "" };
}

// A renamed profile keeps its favourites and its downloaded remote files
// (keys "profile|url"). Returns new copies; a name already holding
// favourites gets the old ones added, without repeats.
function renameKeys(favourites, remoteFiles, oldName, newName) {
    const fav = Object.assign({}, favourites);
    if (oldName !== newName && Array.isArray(fav[oldName])) {
        const kept = Array.isArray(fav[newName]) ? fav[newName] : [];
        fav[newName] = kept.concat(fav[oldName].filter(p => kept.indexOf(p) < 0));
        delete fav[oldName];
    }
    const remote = {};
    for (const k in remoteFiles) {
        const moved = oldName !== newName && k.indexOf(oldName + "|") === 0;
        remote[moved ? newName + k.slice(oldName.length) : k] = remoteFiles[k];
    }
    return { favourites: fav, remoteFiles: remote };
}

// The source `step` away from `cur`, wrapping round.
function nextSource(sources, cur, step) {
    const i = sources.indexOf(cur);
    const n = sources.length;
    return sources[(((i < 0 ? 0 : i) + step) % n + n) % n];
}

// ── Wallhaven ──
// The search address. The API key itself is never in it (it is sent as a
// header); only whether there is one: without, purity is SFW only.
function wallhavenUrl(filters, apiKey, query, page, seed) {
    const key = (apiKey || "").trim();
    const p = [];
    p.push("categories=" + encodeURIComponent(filters.categories));
    p.push("purity=" + encodeURIComponent(key === "" ? "100" : filters.purity));
    p.push("sorting=" + encodeURIComponent(filters.sorting));
    if (filters.sorting === "toplist")
        p.push("topRange=" + encodeURIComponent(filters.topRange));
    if (filters.ratios)
        p.push("ratios=" + encodeURIComponent(filters.ratios));
    if (filters.atleast)
        p.push("atleast=" + encodeURIComponent(filters.atleast));
    if (query)
        p.push("q=" + encodeURIComponent(query));
    if (filters.sorting === "random" && page > 1 && seed)
        p.push("seed=" + encodeURIComponent(seed));
    p.push("page=" + page);
    return "https://wallhaven.cc/api/v1/search?" + p.join("&");
}

function parseWallhaven(text) {
    let j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return { error: "bad-reply" };
    }
    if (!j || !Array.isArray(j.data))
        return { error: (j && typeof j.error === "string") ? j.error : "bad-reply" };
    const items = [];
    for (const d of j.data) {
        if (!d || typeof d.path !== "string")
            continue;
        items.push({
            id: String(d.id),
            url: d.path,
            // "original" keeps the picture's shape ("large" is cut to 16:9).
            thumb: (d.thumbs && (d.thumbs.original || d.thumbs.large)) || d.path,
            name: d.path.split("/").pop(),
            resolution: d.resolution || "",
            size: d.file_size || 0,
            remote: "wallhaven"
        });
    }
    const meta = j.meta || {};
    return { items: items, lastPage: meta.last_page || 1, seed: meta.seed || "" };
}

// ── GitHub ──
function githubTreeUrl(repo) {
    return "https://api.github.com/repos/" + repo + "/git/trees/HEAD?recursive=1";
}

function rawUrl(repo, path) {
    return "https://raw.githubusercontent.com/" + repo + "/HEAD/" + path.split("/").map(encodeURIComponent).join("/");
}

// The wallpapers in a repo's tree, under `folder` when one is pinned. Each
// item's `folder` is its directory below the pin; `folders` are the first
// level of those (the repo's top level when nothing is pinned).
// `repo` (optional) fills each item's raw `url`.
function parseGithubTree(text, folder, repo) {
    let j;
    try {
        j = JSON.parse(text);
    } catch (e) {
        return { error: "bad-reply" };
    }
    if (!j || typeof j !== "object")
        return { error: "bad-reply" };
    if (!Array.isArray(j.tree)) {
        const m = typeof j.message === "string" ? j.message : "";
        if (/rate limit/i.test(m))
            return { error: "rate-limit" };
        if (m === "Not Found")
            return { error: "not-found" };
        return { error: "bad-reply" };
    }
    const pin = (folder || "").replace(/^\/+|\/+$/g, "");
    const prefix = pin === "" ? "" : pin + "/";
    const items = [];
    const seen = {};
    for (const e of j.tree) {
        if (!e || e.type !== "blob" || typeof e.path !== "string")
            continue;
        if (e.path.indexOf(prefix) !== 0)
            continue;
        const parts = e.path.slice(prefix.length).split("/");
        const name = parts.pop();
        if (!isWallpaper(name))
            continue;
        items.push({ path: e.path, name: name, folder: parts.join("/"), url: repo ? rawUrl(repo, e.path) : "" });
        if (parts.length > 0)
            seen[parts[0]] = true;
    }
    return { items: items, folders: Object.keys(seen).sort(), truncated: j.truncated === true };
}

// Case-insensitive match on name or folder.
function filterByName(items, query) {
    const q = (query || "").trim().toLowerCase();
    if (q === "")
        return items.slice();
    return items.filter(it => it.name.toLowerCase().indexOf(q) >= 0 || (it.folder || "").toLowerCase().indexOf(q) >= 0);
}
