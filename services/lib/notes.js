.pragma library

// Notes are Markdown files in one folder, so any editor can open them. These
// are the rules for their titles, new file names, reading the folder
// listing, and which files may be written.

// The first line with text, without Markdown's leading #s.
function titleOf(text) {
    const line = String(text).split("\n").map(l => l.replace(/^\s*#+\s*/, "").trim()).find(l => l !== "");
    return line === undefined ? "New note" : line.slice(0, 60);
}

// The next line with text after the title.
function previewOf(text) {
    const lines = String(text).split("\n").map(l => l.replace(/^\s*#+\s*/, "").trim()).filter(l => l !== "");
    return lines.length > 1 ? lines[1].slice(0, 80) : "";
}

function pad(n) {
    return n < 10 ? "0" + n : String(n);
}

// "2026-11-03 14-05-09.md", with -2, -3… when that's taken.
function newName(date, existing) {
    const base = date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate()) + " " + pad(date.getHours()) + "-" + pad(date.getMinutes()) + "-" + pad(date.getSeconds());
    let name = base + ".md";
    for (let i = 2; existing.indexOf(name) !== -1; i++)
        name = base + "-" + i + ".md";
    return name;
}

// The folder as listed ("path\tmtime\0head\0" records), newest first.
function parseListing(out) {
    const parts = out.split("\0");
    const notes = [];
    for (let i = 0; i + 1 < parts.length; i += 2) {
        const tab = parts[i].lastIndexOf("\t");
        if (tab <= 0)
            continue;
        const mtime = Number(parts[i].slice(tab + 1));
        notes.push({ path: parts[i].slice(0, tab), mtime: isFinite(mtime) ? mtime : 0, head: parts[i + 1] });
    }
    return notes.sort((a, b) => b.mtime - a.mtime);
}

// A pending autosave always writes to the note that was typed in, even if
// another note has been opened since.
function saveTarget(openPath, typedPath) {
    return typedPath;
}

// Whether `path` is a note directly in the folder: only those are ever
// written, removed or trashed, whatever a listing said.
function isNotePath(path, dir) {
    const prefix = dir + "/";
    if (!path.startsWith(prefix))
        return false;
    const name = path.slice(prefix.length);
    return name.length > 3 && name.endsWith(".md") && !/[\/\x00-\x1f]/.test(name);
}

// The notes folder from its setting ("" = the default; ~ = home).
function expandDir(setting, home, defaultDir) {
    const s = String(setting).trim();
    const dir = s === "" ? (defaultDir || home + "/.local/share/vesta/notes") : s.replace(/^~(?=\/|$)/, home);
    return dir.length > 1 ? dir.replace(/\/+$/, "") : dir;
}

// Whether leaving a note removes it: only when it's known to be empty (it
// was read, or just made, and is blank). A note still loading, or one that
// couldn't be read, is never removed.
function removeOnLeave(text, known) {
    return known && String(text).trim() === "";
}
