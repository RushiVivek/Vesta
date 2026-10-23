pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// Regular workspaces per monitor. Special workspaces (negative ids) are left
// out on purpose: they get their own treatment in a later stage.
Singleton {
    // [{ id, active, occupied }] for one monitor, by id. `active` = the one
    // showing on that monitor (each monitor has its own).
    function forMonitor(name: string): var {
        return Hyprland.workspaces.values
            .filter(ws => ws.id > 0 && ws.monitor?.name === name)
            .sort((a, b) => a.id - b.id)
            .map(ws => ({
                id: ws.id,
                active: ws.active,
                occupied: ws.toplevels.values.length > 0
            }));
    }

    function focus(id: int) {
        Hypr.dispatch("hl.dsp.focus({ workspace = " + id + " })");
    }
}
