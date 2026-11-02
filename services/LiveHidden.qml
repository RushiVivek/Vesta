pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Keeps windows on hidden workspaces drawing while the overview or Alt+Tab
// is open, so their pictures move. Hyprland stops asking a hidden window to
// draw; its `render_unfocused` rule keeps asking (misc:render_unfocused_fps
// times a second). Hyprland only picks that rule up when a window's rules
// are re-checked, which `set_prop` doesn't do, so the windows are tagged
// instead and a rule matching the tag turns it on. All undone on close, and
// at start in case the shell stopped while it was on.
Singleton {
    id: root

    readonly property string tag: "vesta-live"
    readonly property int fps: 15
    readonly property string marker: Paths.cacheDir + "/live-hidden.json"

    // Addresses tagged now.
    property var tagged: []
    // The fps option as it was before (-1: not changed).
    property int savedFps: -1

    function tagLua(address: string, on: bool): string {
        return 'hl.dispatch(hl.dsp.window.tag({ tag = "' + (on ? "+" : "-") + root.tag + '", window = "address:' + address + '" }))';
    }

    // Tags `addresses` (the hidden windows the view shows); called again
    // while open, only the new ones are tagged.
    function hold(addresses: var) {
        const fresh = addresses.filter(a => root.tagged.indexOf(a) < 0);
        if (fresh.length === 0)
            return;
        const first = root.tagged.length === 0;
        root.tagged = root.tagged.concat(fresh);
        if (!first) {
            Hypr.evalLua(fresh.map(a => root.tagLua(a, true)).join("\n"));
            return;
        }
        Hypr.run(["hyprctl", "getoption", "misc:render_unfocused_fps", "-j"], out => {
            let v = -1;
            try {
                v = JSON.parse(out).int;
            } catch (e) {}
            if (typeof v !== "number")
                v = -1;
            root.savedFps = v;
            // For the next start, should the shell stop before release.
            marker.setText(JSON.stringify({ fps: v }));
        });
        const lines = ['hl.window_rule({ name = "vesta-live-hidden", match = { tag = "' + root.tag + '" }, render_unfocused = true })', 'hl.config({ misc = { render_unfocused_fps = ' + root.fps + ' } })'];
        for (const a of fresh)
            lines.push(root.tagLua(a, true));
        Hypr.evalLua(lines.join("\n"));
    }

    function release() {
        if (root.tagged.length === 0)
            return;
        const lines = root.tagged.map(a => root.tagLua(a, false));
        root.tagged = [];
        if (root.savedFps > 0)
            lines.push('hl.config({ misc = { render_unfocused_fps = ' + root.savedFps + ' } })');
        root.savedFps = -1;
        Hypr.evalLua(lines.join("\n"));
        marker.setText("");
    }

    // A leftover from a shell that stopped while holding: every window
    // loses the tag, and the fps option goes back.
    function cleanUp(saved: var) {
        Hypr.run(["hyprctl", "clients", "-j"], out => {
            let clients = [];
            try {
                clients = JSON.parse(out);
            } catch (e) {}
            const lines = clients.filter(c => (c.tags ?? []).some(t => t.replace(/\*$/, "") === root.tag)).map(c => root.tagLua(c.address, false));
            if (saved && typeof saved.fps === "number" && saved.fps > 0)
                lines.push('hl.config({ misc = { render_unfocused_fps = ' + saved.fps + ' } })');
            if (lines.length > 0)
                Hypr.evalLua(lines.join("\n"));
        });
    }

    FileView {
        id: marker
        path: root.marker
        blockLoading: true
        printErrors: false
    }

    Component.onCompleted: {
        let saved = null;
        try {
            saved = JSON.parse(marker.text());
        } catch (e) {}
        root.cleanUp(saved);
        if (saved)
            marker.setText("");
    }
}
