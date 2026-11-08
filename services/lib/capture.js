.pragma library

// Screenshots and screen recordings: file names, the window outlines slurp
// lets you pick from, the recorder's command, the recording timer's text and
// reading the Gallery's folder listing.

function pad(n) {
    return (n < 10 ? "0" : "") + n;
}

// "Screenshot_2026-11-03_14-05-09.png", with -2, -3… if `taken` (names
// already in the folder) has it.
function fileName(prefix, ext, d, taken) {
    const base = prefix + "_" + d.getFullYear() + "-" + pad(d.getMonth() + 1) + "-" + pad(d.getDate())
        + "_" + pad(d.getHours()) + "-" + pad(d.getMinutes()) + "-" + pad(d.getSeconds());
    let name = base + "." + ext;
    for (let n = 2; taken.indexOf(name) !== -1; n++)
        name = base + "-" + n + "." + ext;
    return name;
}

// What `slurp -r` reads: one "x,y wxh title" line per window shown on a
// monitor right now (its workspace is in `shownWorkspaces`). Coordinates
// are global and logical, as Hyprland gives them.
function windowRects(wins, shownWorkspaces) {
    return wins.filter(w => shownWorkspaces.indexOf(w.workspace) !== -1)
        .map(w => Math.round(w.x) + "," + Math.round(w.y) + " " + Math.round(w.w) + "x" + Math.round(w.h)
            + " " + w.title.replace(/[\r\n]+/g, " ") + "\n")
        .join("");
}

// The gpu-screen-recorder command. `target` is a monitor name or "region"
// (then `geometry` is "WxH+X+Y"); the sound is the desktop's, the
// microphone's, both or none.
function recorderArgs(target, geometry, file, mic, desktop) {
    const args = ["gpu-screen-recorder", "-w", target];
    if (target === "region")
        args.push("-region", geometry);
    args.push("-f", "60", "-c", "mp4");
    const sound = (desktop ? ["default_output"] : []).concat(mic ? ["default_input"] : []);
    if (sound.length > 0)
        args.push("-a", sound.join("|"));
    args.push("-o", file);
    return args;
}

// How long it's been recording: "0:07", "12:30", "1:02:03".
function elapsed(ms) {
    const s = Math.max(0, Math.floor(ms / 1000));
    const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60;
    return (h > 0 ? h + ":" + pad(m) : String(m)) + ":" + pad(s % 60);
}

var VIDEO = /\.(mp4|mkv|webm)$/i;

// The Gallery's listing ("<mtime>\t<path>\0" each) → [{ path, mtime, video }],
// newest first, at most `limit`.
function parseGallery(out, limit) {
    const items = [];
    for (const entry of out.split("\0")) {
        const tab = entry.indexOf("\t");
        if (tab < 1)
            continue;
        const mtime = parseFloat(entry.slice(0, tab));
        const path = entry.slice(tab + 1);
        if (isNaN(mtime) || path === "")
            continue;
        items.push({ path: path, mtime: mtime, video: VIDEO.test(path) });
    }
    items.sort((a, b) => b.mtime - a.mtime);
    return items.slice(0, limit);
}

// slurp commands. slurp reads predefined boxes from stdin whenever it isn't
// a terminal, and waits for it to close before showing anything, so stdin
// is always closed (or fed and closed) here.
function slurpRegion(format) {
    const args = ["sh", "-c", 'exec slurp -d "$@" </dev/null', "sh"];
    return format !== "" ? args.concat(["-f", format]) : args;
}

// Pick a window: its outline boxes (windowRects) on stdin.
function slurpWindow(rects) {
    return ["sh", "-c", 'printf "%s" "$1" | slurp -r', "sh", rects];
}
