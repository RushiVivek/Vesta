import QtQuick
import Quickshell
import qs.core
import qs.services
import "../../services/lib/settingspages.js" as SP

// Everything the spotlight offers besides apps: Vesta's own views, the
// quick-settings switches (flipped in place, nothing opens) and Settings
// pages. Each row only when what it needs is installed or present.
// A row: { id, kind, name, subtitle, icon (code point), extra, run }.
QtObject {
    id: root

    function has(component: string): bool {
        return Registry.components.indexOf(component) !== -1;
    }

    // Every row closes the launcher. A toggle then flips at once; anything
    // else (it may open a panel) runs once the launcher has gone, so the
    // panel keeps the keyboard (see LauncherPanel).
    function row(id, kind, name, icon, act, subtitle) {
        return {
            id: id, kind: kind, name: name, icon: icon, subtitle: subtitle ?? "", extra: [],
            run: () => {
                if (kind === "Toggle") {
                    LauncherPanel.close();
                    act();
                } else {
                    LauncherPanel.closeThen(act);
                }
            }
        };
    }

    function onOff(on: bool): string {
        return on ? "On" : "Off";
    }

    readonly property var commands: {
        const out = [];
        if (has("overview")) {
            out.push(row("cmd:focus", "Vesta", "Open overview", 0xF0570, () => OverviewPanel.toggle("focus")));
            out.push(row("cmd:grid", "Vesta", "Open overview grid", 0xF0570, () => OverviewPanel.toggle("grid")));
        }
        if (has("power"))
            out.push(row("cmd:power", "Vesta", "Open power screen", 0xF0425, () => PowerPanel.open = true));
        if (has("sysmon"))
            out.push(row("cmd:sysmon", "Vesta", "Open system monitor", 0xF012A, () => SysmonPanel.show()));
        if (has("wallpaper"))
            out.push(row("cmd:wallpaper", "Vesta", "Open wallpaper picker", 0xF02E9, () => WallpaperPanel.show("browse")));
        if (has("quicksettings"))
            out.push(row("cmd:quicksettings", "Vesta", "Open quick settings", 0xF0493, () => QuickSettings.show("main")));
        if (has("settings"))
            out.push(row("cmd:settings", "Vesta", "Open Settings", 0xF0493, () => SettingsPanel.show("look")));
        for (const n of Mode.names) {
            if (n !== Mode.current)
                out.push(row("cmd:mode-" + n, "Vesta", "Switch to " + (Mode.defs[n]?.displayName ?? n) + " mode", 0xF03D8, () => Mode.set(n)));
        }
        return out;
    }

    readonly property var toggles: {
        const out = [];
        if (Network.wifi !== null)
            out.push(row("toggle:wifi", "Toggle", "Toggle Wi-Fi", 0xF05A9, () => Network.setWifiOn(!Network.wifiOn), onOff(Network.wifiOn)));
        if (Bluetooth.available)
            out.push(row("toggle:bluetooth", "Toggle", "Toggle Bluetooth", 0xF00AF, () => Bluetooth.setOn(!Bluetooth.on), onOff(Bluetooth.on)));
        // Notifs is only read when notifications are installed: reading it
        // starts Vesta's notification server.
        if (has("notifications"))
            out.push(row("toggle:dnd", "Toggle", "Toggle Do not disturb", 0xF009B, () => Notifs.toggleDnd(), onOff(Notifs.dnd)));
        // The inhibitor that makes caffeine work lives in quick settings.
        if (has("quicksettings"))
            out.push(row("toggle:caffeine", "Toggle", "Toggle Caffeine", 0xF0176, () => Caffeine.toggle(), onOff(Caffeine.on)));
        if (NightLight.available)
            out.push(row("toggle:nightlight", "Toggle", "Toggle Night light", 0xF0594, () => NightLight.toggle(), onOff(NightLight.on)));
        out.push(row("toggle:powerprofile", "Toggle", "Next power profile", 0xF0F85, () => PowerProfile.cycle(), PowerProfile.label));
        return out;
    }

    readonly property var pages: has("settings")
        ? SP.shown(Registry.components).filter(p => p.file !== "").map(p => row("page:" + p.id, "Settings", "Open " + p.name + " settings", p.icon, () => SettingsPanel.show(p.id)))
        : []

    // Each background app (components/specials): shows its special workspace,
    // starting the app first if it isn't running.
    readonly property var backgroundApps: has("specials")
        ? Specials.apps.map(a => row("special:" + a.name, "Background app", "Show " + a.name, 0xF0328, () => Specials.pick(a.name)))
        : []

    readonly property var rows: commands.concat(backgroundApps, toggles, pages)
}
