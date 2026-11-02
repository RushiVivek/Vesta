.pragma library

// Pure helpers for the Lyrics service: where a song's lyrics might be (its
// tags, a .lrc file beside it, LRCLIB), and reading LRC text into timed lines.

// A local path for a file:// URL, "" for anything else (or a broken one).
// The URL comes from whatever player is running, so only an absolute path
// on this machine (no host but localhost) gets through: never something
// ffprobe could read as an option or another kind of URL.
function fileFromUrl(url) {
    if (typeof url !== "string" || !url.startsWith("file://"))
        return "";
    let rest = url.slice("file://".length);
    if (rest.startsWith("localhost/"))
        rest = rest.slice("localhost".length);
    if (!rest.startsWith("/"))
        return "";
    try {
        return decodeURIComponent(rest);
    } catch (e) {
        return "";
    }
}

// The .lrc that would sit beside `path`: same name, .lrc extension.
function lrcPathFor(path) {
    if (path === "")
        return "";
    const slash = path.lastIndexOf("/");
    const dot = path.lastIndexOf(".");
    return (dot > slash ? path.slice(0, dot) : path) + ".lrc";
}

// The lyrics in ffprobe's `-show_entries format_tags -of json` output.
// Tag names vary in case and may carry a language (LYRICS-eng); a synced
// tag wins over a plain one, whatever it's called.
function fromTags(json) {
    let tags;
    try {
        tags = JSON.parse(json)?.format?.tags;
    } catch (e) {
        return "";
    }
    if (!tags || typeof tags !== "object")
        return "";
    let synced = "", plain = "";
    for (const key in tags) {
        const k = key.toUpperCase();
        const v = String(tags[key] ?? "");
        if (v.trim() === "")
            continue;
        if (k === "SYNCEDLYRICS")
            synced = synced || v;
        else if (k === "LYRICS" || k === "UNSYNCEDLYRICS" || k.startsWith("LYRICS-"))
            (isSynced(v) ? (synced = synced || v) : (plain = plain || v));
    }
    return synced || plain;
}


function isSynced(text) {
    return /^\s*\[\d+:\d{1,2}(?:[.:]\d{1,3})?\]/m.test(text);
}

// Enhanced LRC's word stamps in a line's text ("<00:01.50>cry "): the words
// with their times, or null when the line has none. Text before the first
// stamp starts with the line (t -1, filled in by the caller).
function splitWords(rest) {
    const re = /<(\d+):(\d{1,2})(?:[.:](\d{1,3}))?>/g;
    if (!re.test(rest))
        return null;
    re.lastIndex = 0;
    const words = [];
    let t = -1, from = 0, m;
    while ((m = re.exec(rest)) !== null) {
        if (m.index > from)
            words.push({ t: t, text: rest.slice(from, m.index) });
        const frac = m[3] ? parseInt(m[3], 10) / Math.pow(10, m[3].length) : 0;
        t = parseInt(m[1], 10) * 60 + parseInt(m[2], 10) + frac;
        from = m.index + m[0].length;
    }
    if (from < rest.length)
        words.push({ t: t, text: rest.slice(from) });
    return words.filter(w => w.text.trim() !== "");
}

// How good a lyrics text is: 3 timed word by word, 2 timed by line,
// 1 plain, 0 none. A better one found online wins over a local one.
function rank(text) {
    if (String(text ?? "").trim() === "")
        return 0;
    const r = parseLrc(text);
    return r.words ? 3 : r.synced ? 2 : 1;
}

// The cache keeps each online answer with when it came: found lyrics stay,
// "none" is asked again after a week (LRCLIB grows).
var NONE_KEEP_MS = 7 * 24 * 3600 * 1000;

function cacheEntry(text, now) {
    return JSON.stringify({ text: text, at: now });
}

// The cached lyrics, "" for a recent "none", null when there's nothing
// usable (missing, junk, or a "none" too old or without a date).
function cacheText(json, now) {
    let o = null;
    try {
        o = JSON.parse(json);
    } catch (e) {
        return null;
    }
    if (!o || typeof o.text !== "string")
        return null;
    if (o.text !== "")
        return o.text;
    return typeof o.at === "number" && now - o.at < NONE_KEEP_MS ? "" : null;
}

// The line being sung, word by word: what's been sung in `sung`, the rest
// in `rest` (StyledText, the words escaped).
function karaoke(words, seconds, sung, rest) {
    const esc = s => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    let done = "", todo = "";
    for (const w of words)
        (w.t <= seconds ? (done += w.text) : (todo += w.text));
    return (done !== "" ? '<font color="' + sung + '">' + esc(done) + "</font>" : "")
        + (todo !== "" ? '<font color="' + rest + '">' + esc(todo) + "</font>" : "");
}

// LRC (or plain) text into { synced, lines: [{ t, text }] }, sorted by time.
// t is in seconds, -1 for plain lyrics. [offset:+ms] moves every line
// earlier by that much (the LRC convention); other [key:value] headers are
// dropped.
function parseLrc(text) {
    const rows = String(text ?? "").replace(/\r/g, "").split("\n");
    if (!isSynced(text ?? "")) {
        while (rows.length > 0 && rows[rows.length - 1].trim() === "")
            rows.pop();
        while (rows.length > 0 && rows[0].trim() === "")
            rows.shift();
        return { synced: false, words: false, lines: rows.map(r => ({ t: -1, text: r.trim() })) };
    }
    let offset = 0;
    const lines = [];
    for (const row of rows) {
        const header = /^\s*\[([A-Za-z]+):(.*)\]\s*$/.exec(row);
        if (header) {
            if (header[1].toLowerCase() === "offset")
                offset = (parseFloat(header[2]) || 0) / 1000;
            continue;
        }
        const times = [];
        let rest = row.replace(/^\s+/, "");
        let m;
        while ((m = /^\[(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]/.exec(rest)) !== null) {
            const frac = m[3] ? parseInt(m[3], 10) / Math.pow(10, m[3].length) : 0;
            times.push(parseInt(m[1], 10) * 60 + parseInt(m[2], 10) + frac);
            rest = rest.slice(m[0].length);
        }
        const words = splitWords(rest);
        for (const t of times) {
            const line = { t: t, text: words ? words.map(w => w.text).join("").trim() : rest.trim() };
            if (words)
                line.words = words.map(w => ({ t: w.t < 0 ? t : w.t, text: w.text }));
            lines.push(line);
        }
    }
    for (const l of lines) {
        l.t = Math.max(0, l.t - offset);
        for (const w of l.words ?? [])
            w.t = Math.max(0, w.t - offset);
    }
    lines.sort((a, b) => a.t - b.t);
    return { synced: true, words: lines.some(l => l.words), lines: lines };
}

// Whether synced lyrics can follow the song: a player that doesn't report
// where it is gets them shown as plain text.
function timed(synced, positionKnown) {
    return synced && positionKnown;
}

// Whether the lyrics follow the song again: not for 4 s after you last
// scrolled them yourself.
var FOLLOW_PAUSE_MS = 4000;

function follows(scrolledAt, now) {
    return now - scrolledAt >= FOLLOW_PAUSE_MS;
}

// The line being sung at `seconds`: the last one that has started. -1
// before the first line, and always for plain lyrics.
function lineAt(lines, seconds) {
    let at = -1;
    for (let i = 0; i < lines.length; i++) {
        if (lines[i].t < 0 || lines[i].t > seconds)
            break;
        at = i;
    }
    return at;
}

// LRCLIB's exact-match lookup. Album and duration narrow it when known.
function lrclibUrl(artist, title, album, length) {
    if (!artist || !title)
        return "";
    let q = "artist_name=" + encodeURIComponent(artist) + "&track_name=" + encodeURIComponent(title);
    if (album)
        q += "&album_name=" + encodeURIComponent(album);
    if (length > 0)
        q += "&duration=" + Math.round(length);
    return "https://lrclib.net/api/get?" + q;
}

// The lyrics in an LRCLIB answer, synced if it has them.
function fromLrclib(json) {
    try {
        const o = JSON.parse(json);
        return o?.syncedLyrics || o?.plainLyrics || "";
    } catch (e) {
        return "";
    }
}

// curl's output for an LRCLIB lookup (`-w "\n%{http_code}"`): the lyrics,
// and whether the answer is worth remembering. A found song and a 404 (no
// lyrics) are; anything else (503 "busy", no network) is tried again next
// time.
function lrclibReply(output) {
    const s = String(output ?? "");
    const nl = s.lastIndexOf("\n");
    const status = s.slice(nl + 1).trim();
    if (status === "200")
        return { remember: true, text: fromLrclib(s.slice(0, nl)) };
    if (status === "404")
        return { remember: true, text: "" };
    return { remember: false, text: "" };
}

// Which song an answer belongs to, so a late one for the previous song is
// never shown on the next.
function trackKey(artist, title, album) {
    return [artist, title, album].map(s => String(s ?? "").trim().toLowerCase()).join("\u001f");
}
