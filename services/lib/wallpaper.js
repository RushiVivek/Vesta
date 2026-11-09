.pragma library

// The decisions behind the wallpaper picker (components/wallpaper/): settings
// cleanup, the set command, sorting, profiles and the Wallhaven / GitHub
// requests and replies. Pure, so they're tested on their own
// (tests/tst_wallpaper.qml).

const STYLES = ["flat", "cover", "arc", "deck", "slices"];
const SORTS = ["name", "newest", "colour"];
const FITS = ["fill", "fit", "stretch", "center"];
const SOURCES = ["folder", "favourites", "wallhaven", "github"];

// Each profile has its own of these (in its `settings`); the rest are shared.
const PROFILE_KEYS = ["style", "miniStrip", "sort", "defaultFit", "wallhaven", "githubRepos"];

const PROFILE_DEFAULTS = {
    style: "flat",
    miniStrip: true,
    sort: "name",
    defaultFit: "fill",
    wallhaven: { categories: "111", purity: "100", sorting: "toplist", topRange: "1M", ratios: "", atleast: "" },
    githubRepos: []
};

function copy(v) {
    return JSON.parse(JSON.stringify(v));
}

// The shared keys, the profiles, and the active profile's settings repeated
// at the top (the shape normalize returns).
const DEFAULTS = Object.assign({
    profiles: [{ name: "Default", folder: "~/Pictures/wallpapers", settings: copy(PROFILE_DEFAULTS) }],
    activeProfile: "Default",
    wallpaperCommand: "awww img --resize {fit} -t none {}",
    closeOnSet: true,
    wallhavenApiKey: "",
    githubToken: ""
}, copy(PROFILE_DEFAULTS));

function oneOf(v, list, def) {
    return list.indexOf(v) >= 0 ? v : def;
}

function str(v, def) {
    return typeof v === "string" ? v : def;
}

function bool(v, def) {
    return typeof v === "boolean" ? v : def;
}

function isObject(v) {
    return !!v && typeof v === "object" && !Array.isArray(v);
}

// One per-profile key cleaned; undefined when `v` isn't usable at all.
function profileValue(key, v) {
    if (key === "style")
        return oneOf(v, STYLES, undefined);
    if (key === "sort")
        return oneOf(v, SORTS, undefined);
    if (key === "defaultFit")
        return oneOf(v, FITS, undefined);
    if (key === "miniStrip")
        return bool(v, undefined);
    if (key === "wallhaven") {
        if (!isObject(v))
            return undefined;
        const out = {};
        for (const k in PROFILE_DEFAULTS.wallhaven)
            out[k] = str(v[k], PROFILE_DEFAULTS.wallhaven[k]);
        return out;
    }
    if (key === "githubRepos") {
        if (!Array.isArray(v))
            return undefined;
        const out = [];
        for (const g of v) {
            if (g && typeof g.repo === "string" && /^[\w.-]+\/[\w.-]+$/.test(g.repo))
                out.push({ repo: g.repo, folder: str(g.folder, "") });
        }
        return out;
    }
    return undefined;
}

// A profile's settings: its own value, else the top-level one (a file from
// before profiles had settings: every profile starts with what it said),
// else the default.
function profileSettings(own, top) {
    const o = isObject(own) ? own : {};
    const out = {};
    for (const k of PROFILE_KEYS) {
        let v = profileValue(k, o[k]);
        if (v === undefined)
            v = profileValue(k, top[k]);
        out[k] = v === undefined ? copy(PROFILE_DEFAULTS[k]) : v;
    }
    return out;
}

// Every key valid or its default; never the input itself. The active
// profile's settings are repeated at the top (s.style, s.wallhaven...).
function normalize(raw) {
    const r = isObject(raw) ? raw : {};
    const out = copy(DEFAULTS);

    const profiles = [];
    if (Array.isArray(r.profiles)) {
        for (const p of r.profiles) {
            if (!p || typeof p.name !== "string" || typeof p.folder !== "string")
                continue;
            if (p.name === "" || p.folder === "")
                continue;
            if (profiles.some(q => q.name === p.name))
                continue;
            const entry = { name: p.name, folder: p.folder, settings: profileSettings(p.settings, r) };
            if (p.hidden === true)
                entry.hidden = true;
            profiles.push(entry);
        }
    }
    if (profiles.length > 0)
        out.profiles = profiles;
    else
        out.profiles[0].settings = profileSettings(null, r);
    // Always one to open: all hidden, the first shows again.
    if (out.profiles.every(p => p.hidden))
        delete out.profiles[0].hidden;
    // The file never opens on a hidden profile (it is picked per session).
    const shown = visibleProfiles(out.profiles);
    out.activeProfile = shown.some(p => p.name === r.activeProfile) ? r.activeProfile : shown[0].name;

    out.wallpaperCommand = (typeof r.wallpaperCommand === "string" && r.wallpaperCommand.trim() !== "") ? r.wallpaperCommand : DEFAULTS.wallpaperCommand;
    out.closeOnSet = bool(r.closeOnSet, DEFAULTS.closeOnSet);
    out.wallhavenApiKey = str(r.wallhavenApiKey, "");
    out.githubToken = str(r.githubToken, "");

    // A copy, so changing s.wallhaven never changes the profile's.
    Object.assign(out, copy(out.profiles.find(p => p.name === out.activeProfile).settings));
    return out;
}

// What goes in the file: the settings without the active profile's
// repeated at the top.
function forDisk(s) {
    const out = copy(s);
    for (const k of PROFILE_KEYS)
        delete out[k];
    return out;
}

// The file after `change` ({ key: value }) to the cleaned settings `s`. A
// per-profile key goes to the active profile (the new one, when the change
// switches profile too, else `target` when it is a profile: the one in use,
// which may be a hidden one never saved as active); the rest to the top. A
// `profiles` change should carry whole entries: a missing or partial
// `settings` has its gaps filled from the active profile's values, not that
// profile's own.
function applyChange(s, change, target) {
    const next = copy(s);
    for (const k in change) {
        if (PROFILE_KEYS.indexOf(k) < 0)
            next[k] = change[k];
    }
    const n = normalize(next);
    const into = !("activeProfile" in change) && n.profiles.some(q => q.name === target) ? target : n.activeProfile;
    const p = n.profiles.find(q => q.name === into);
    for (const k in change) {
        if (PROFILE_KEYS.indexOf(k) >= 0)
            p.settings[k] = copy(change[k]);
    }
    return forDisk(normalize(n));
}

// The settings with each installed mode's wallpaper profile added (virtual:
// never written to the file). `modeProfiles` is [{ name, folder }], `pick`
// the profile chosen in the picker this mode ("" = none), `modeProfile` the
// active mode's profile name ("" in Normal). A mode profile shares the look
// settings of the user's own active profile, which stays `realActive`. A
// pick of the user's own (a hidden one, which the file never holds as
// active) becomes `realActive`, its settings repeated at the top.
function withModeProfiles(s, modeProfiles, pick, modeProfile) {
    const out = copy(s);
    const real = out.profiles.find(p => p.name === s.activeProfile);
    let shownMode = "";
    for (const m of modeProfiles) {
        // A user profile with the same name keeps it; both stay reachable.
        const name = out.profiles.some(p => p.name === m.name) ? m.name + " (mode)" : m.name;
        out.profiles.push({ name: name, folder: m.folder, settings: copy(real.settings), fixed: true });
        if (m.name === modeProfile)
            shownMode = name;
    }
    const exists = n => n !== "" && out.profiles.some(p => p.name === n);
    out.activeProfile = [pick, shownMode].find(exists) || s.activeProfile;
    const picked = out.profiles.find(p => p.name === out.activeProfile && !p.fixed);
    out.realActive = picked ? picked.name : s.activeProfile;
    if (picked)
        Object.assign(out, copy(picked.settings));
    return out;
}

// The user's own profiles from a combined list (what the editor may save).
function ownProfiles(list) {
    return list.filter(p => !p.fixed);
}

// The profiles the picker lists, steps through and keeps into.
function visibleProfiles(list) {
    return list.filter(p => !p.hidden);
}

// The hidden profile `text` names exactly (the search field's secret), or "".
function hiddenNamed(list, text) {
    const n = String(text).trim();
    const p = list.find(q => q.hidden && q.name === n);
    return p ? p.name : "";
}

// The arguments after `matugen`. "image" takes the colours from a still,
// "json" imports a mode's fixed colour file, which is dark only.
function matugenArgs(kind, path, scheme) {
    if (kind === "json")
        return ["json", path, "-m", "dark"];
    // --source-color-index keeps it from asking which colour to use.
    return ["image", path, "-m", scheme, "--source-color-index", "0"];
}

// A mode's colour file (ModeDef.matugen) as matugen should read it. User
// templates are written for `matugen image`, which gives them {{mode}} and
// {{image}}; `matugen json` doesn't, and stops at the first template that
// reads one, leaving kitty, yazi and GTK on the old colours. So both are
// added, as an image run of the current wallpaper would set them, unless the
// file has its own. "" when the file isn't a JSON object.
function modeColours(text, home) {
    let obj;
    try {
        obj = JSON.parse(text);
    } catch (e) {
        return "";
    }
    if (obj === null || typeof obj !== "object" || Array.isArray(obj))
        return "";
    if (obj.mode === undefined)
        obj.mode = "dark";
    if (obj.image === undefined)
        obj.image = home + "/.cache/current_wallpaper";
    return JSON.stringify(obj);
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
// A new profile starts with a copy of `settings` (the active profile's).
function addProfile(list, name, folder, settings) {
    const n = String(name).trim();
    if (n === "" || String(folder).trim() === "")
        return { list: list, error: "empty" };
    if (list.some(p => p.name === n))
        return { list: list, error: "exists" };
    const p = { name: n, folder: folder };
    if (settings)
        p.settings = copy(settings);
    return { list: list.concat([p]), error: "" };
}

// Its settings go with it.
function renameProfile(list, oldName, newName) {
    const n = String(newName).trim();
    if (n === "")
        return { list: list, error: "empty" };
    if (n !== oldName && list.some(p => p.name === n))
        return { list: list, error: "exists" };
    return { list: list.map(p => p.name === oldName ? Object.assign({}, p, { name: n }) : p), error: "" };
}

// A new list with `name` in `folder`, its settings kept.
function refolderProfile(list, name, folder) {
    return list.map(p => p.name === name ? Object.assign({}, p, { folder: folder }) : p);
}

// Hide or show; the last visible one stays visible.
function setHidden(list, name, hidden) {
    const next = list.map(p => {
        if (p.name !== name)
            return p;
        const q = Object.assign({}, p);
        if (hidden)
            q.hidden = true;
        else
            delete q.hidden;
        return q;
    });
    if (visibleProfiles(next).length === 0)
        return { list: list, error: "last" };
    return { list: next, error: "" };
}

// Never the last visible one (a hidden one would have to show).
function removeProfile(list, name) {
    const next = list.filter(p => p.name !== name);
    if (list.length <= 1 || visibleProfiles(next).length === 0)
        return { list: list, error: "last" };
    return { list: next, error: "" };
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
