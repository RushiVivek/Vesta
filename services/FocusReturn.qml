pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core
import "lib/phone.js" as P

// Keeps you on the workspace you went to while a Vesta panel held the
// keyboard (the launcher, Settings, the background-apps menu, the layout
// picker...). When such a panel lets go, Hyprland hands the keyboard to the
// last window it had, and if that's on the workspace you left, it switches
// you back there. Rules in P.afterRelease. The docked phone does its own
// (PhonePanel), and the overview is left alone: changing workspace is what
// it's for.
Singleton {
    id: root

    readonly property bool holding: SettingsPanel.open || PowerPanel.open || QuickSettings.open
        || WallpaperPanel.open || SysmonPanel.open || SpecialsPanel.open || PhonePanel.centre
        || LauncherPanel.view !== ""

    function current(): int {
        return Hyprland.focusedMonitor?.activeWorkspace?.id ?? 0;
    }

    property int startWs: 0
    property int releaseWs: 0

    onHoldingChanged: {
        if (holding) {
            after.stop();
            startWs = current();
        } else {
            releaseWs = current();
            after.restart();
        }
    }

    // After Hyprland's own refocus, which comes as the panel unmaps.
    Timer {
        id: after
        interval: 150
        onTriggered: {
            const target = P.handBack("", Windows.list, [root.releaseWs], Windows.order);
            const d = P.afterRelease(root.startWs, root.releaseWs, root.current(), target);
            if (d.act === "focus")
                Windows.focus(d.window);
            else if (d.act === "workspace")
                Hypr.dispatch("hl.dsp.focus({ workspace = " + d.workspace + " })");
        }
    }
}
