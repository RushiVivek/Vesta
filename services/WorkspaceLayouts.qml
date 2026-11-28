pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "lib/specials.js" as S

// The layouts picked with the layout picker (SUPER+Alt+Tab). Each is a
// runtime hl.workspace_rule, which Hyprland drops on every reload (a mode
// switch reloads), so they're put back after one. A workspace that had
// windows and is empty again goes back to its layout from the Hyprland
// config. The decisions are in lib/specials.js (pickLayout, settlePicks).
Singleton {
    id: root

    // { target: { layout, base, used } }, target as S.layoutRuleTarget.
    property var picks: ({})

    // The layout picked for `target`, or "" if none.
    function layoutOf(target: string): string {
        return picks[target]?.layout ?? "";
    }

    // `live`: the workspace's layout now (Hyprland's tiledLayout).
    function pick(target: string, layout: string, live: string) {
        Hypr.evalLua(S.layoutRuleLua(target, layout));
        save(S.pickLayout(picks, target, layout, live));
        settle();
    }

    function settle() {
        const r = S.settlePicks(picks, Windows.list);
        for (const x of r.reset)
            Hypr.evalLua(S.layoutRuleLua(x.target, x.layout));
        if (r.changed)
            save(r.picks);
    }

    function save(next) {
        picks = next;
        store.setText(JSON.stringify({ instance: instance, picks: next }));
    }

    // Kept on disk so a shell restart keeps them, for this Hyprland session
    // only: a new login starts with none.
    readonly property string instance: Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") ?? ""

    FileView {
        id: store
        path: Paths.cacheDir + "/layouts.json"
        blockLoading: true
        printErrors: false
    }

    // Hyprland may have reloaded while the shell was off, so the saved picks
    // go back on at startup as well as after every reload.
    Component.onCompleted: {
        try {
            const saved = JSON.parse(store.text());
            if (saved?.instance === instance && instance !== "")
                picks = S.normalizePicks(saved.picks);
        } catch (e) {}
        applyAll();
    }

    function applyAll() {
        for (const target of Object.keys(picks))
            Hypr.evalLua(S.layoutRuleLua(target, picks[target].layout));
    }

    // Windows.list is rebuilt (rev) after window events; not before the first
    // one, so a startup list that isn't filled in yet can't empty anything.
    Connections {
        target: Windows
        function onRevChanged() {
            root.settle();
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.applyAll();
        }
    }
}
