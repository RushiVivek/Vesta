pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/wallpaper.js" as W

// The wallpaper picker's choices, in ~/.config/vesta/wallpaper.json. The file
// is read as plain JSON (not a JsonAdapter, whose fixed typed properties can't
// hold hand-edited junk) and cleaned by W.normalize, so a bad key never
// crashes anything. Vesta always writes the cleaned object back. Hand edits
// apply live. Each profile keeps its own look, Wallhaven filters and GitHub
// repos (W.PROFILE_KEYS, in its `settings`); `s` repeats the active one's at
// the top, so s.style etc. follow a profile switch.
// Each installed mode with wallpapers adds a read-only profile (its pack's
// `wallpapers`), opened by default while that mode is on. Those live only in
// `s`, never in the file: writes always start from W.normalize(raw).
Singleton {
    id: root

    // What the file said; anything unreadable counts as empty.
    property var raw: ({})
    // The installed modes' wallpaper profiles, [{ name, folder }].
    readonly property var modeProfiles: Mode.names.map(n => Mode.defs[n].wallpapers).filter(w => w && typeof w.name === "string" && typeof w.folder === "string")
    // The active mode's profile name as the pack gives it ("" in Normal).
    readonly property string modeProfile: Mode.def?.wallpapers?.name ?? ""
    // The profile picked in the picker since the last mode switch, "" for
    // none. Kept in memory only: entering a mode always opens its profile.
    property string sessionPick: ""
    // The settings, every key valid, with the mode profiles added.
    readonly property var s: W.withModeProfiles(W.normalize(raw), modeProfiles, sessionPick, modeProfile)

    Connections {
        target: Mode
        function onSwitched() {
            root.sessionPick = "";
            root.beforeHidden = "";
        }
    }

    // Open a profile in the picker. A user profile is also remembered in the
    // file, as before; a mode or hidden profile only for this session.
    function pickProfile(name: string) {
        const p = s.profiles.find(q => q.name === name);
        if (p && p.hidden && !hiddenActive)
            beforeHidden = sessionPick;
        sessionPick = name;
        if (p && !p.fixed && !p.hidden)
            set("activeProfile", name);
    }
    // True while a hidden profile is open.
    readonly property bool hiddenActive: s.profiles.some(q => q.name === s.activeProfile && q.hidden)
    // The pick to go back to on leaving a hidden profile.
    property string beforeHidden: ""
    // Back to where the hidden profile was entered from (the picker closing,
    // [ or ]).
    function leaveHidden() {
        if (hiddenActive)
            sessionPick = beforeHidden;
    }
    // The profile the file opens on (never a hidden one).
    readonly property string savedActive: W.normalize(raw).activeProfile
    // The active profile's folder, with ~ expanded.
    readonly property string activeFolder: {
        const p = s.profiles.find(q => q.name === s.activeProfile);
        return W.expandHome(p ? p.folder : s.profiles[0].folder, Quickshell.env("HOME"));
    }
    // False until the file has been read.
    property bool ready: false
    // True while the file can't be parsed (a hand edit under way, or a
    // mistake). The last good settings stay in use and the file is never
    // overwritten until it parses again.
    property bool broken: false
    // The text Vesta wrote last; a change event that reads it back is our own.
    property string lastWritten: ""

    // Why a change would be refused, "" when it won't be.
    function refusal(): string {
        return broken ? "Couldn't save — wallpaper.json has an error" : !ready ? "Couldn't save — wallpaper.json is still loading" : "";
    }

    // Change one key; the whole file is rewritten cleaned. A per-profile key
    // changes the active profile's. Refused before the file has been read and
    // while it is broken, so a hand edit is never lost.
    function set(key: string, value: var) {
        const change = ({});
        change[key] = value;
        setMany(change);
    }

    // Several keys in one write (a rename changes the profiles and the
    // active one together).
    function setMany(change: var) {
        if (refusal() !== "") {
            console.warn("WallpaperSettings: not saving " + Object.keys(change).join(", ") + " (" + refusal() + ")");
            return;
        }
        write(W.applyChange(W.normalize(raw), change, s.realActive));
    }

    function write(obj: var) {
        raw = obj;
        lastWritten = JSON.stringify(obj, null, 4) + "\n";
        file.setText(lastWritten);
    }

    FileView {
        id: file
        path: Paths.configDir + "/wallpaper.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const t = text();
            root.ready = true;
            // Our own write read back: nothing new, and the file is good.
            if (t === root.lastWritten) {
                root.broken = false;
                return;
            }
            try {
                root.raw = JSON.parse(t);
                root.broken = false;
            } catch (e) {
                // Mid-edit or broken: keep the last good settings, leave the
                // file alone. (First read: raw is still empty = defaults.)
                root.broken = true;
            }
        }
        // First run: write the defaults so the user has a file to edit.
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound)
                root.write(W.forDisk(W.normalize({})));
            root.ready = true;
        }
    }
}
