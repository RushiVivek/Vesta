pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "lib/lists.js" as Lists

// Keyboard and touchpad options, read live from Hyprland. Setting one goes
// through Hypr as an override: the user's hypr config stays untouched, and
// a later edit there wins again (docs/components/settings.md).
Singleton {
    id: root

    // Property name → Hyprland option.
    readonly property var options: ({
            kbLayout: "input:kb_layout",
            repeatRate: "input:repeat_rate",
            repeatDelay: "input:repeat_delay",
            naturalScroll: "input:touchpad:natural_scroll",
            tapToClick: "input:touchpad:tap_to_click",
            sensitivity: "input:sensitivity"
        })

    // "" = Hyprland's default (us).
    property string kbLayout
    property int repeatRate: 25
    property int repeatDelay: 600
    property bool naturalScroll
    property bool tapToClick
    // Pointer speed, -1 to 1.
    property real sensitivity

    // [{ id, name }] from the system's xkb list.
    property var layouts: []

    // True once Hyprland has been read; before that a change has no base.
    property bool loaded: false

    // Shown at once; the read that follows corrects it if Hyprland refused.
    function set(name: string, value: var) {
        if (!loaded)
            return;
        const live = root[name];
        root[name] = value;
        Hypr.setOption(options[name], value, live);
        refresh();
    }

    function refresh() {
        const names = Object.keys(options);
        Hypr.readOptions(names.map(n => options[n]), values => {
            for (const n of names) {
                const v = values[options[n]];
                if (v !== undefined) {
                    root[n] = v;
                    root.loaded = true;
                }
            }
        });
    }

    // After every check (startup, reloads), once the overrides are back on.
    Connections {
        target: Hypr
        function onOverridesChecked() {
            root.refresh();
        }
    }

    Component.onCompleted: refresh()

    FileView {
        id: evdev
        path: "/usr/share/X11/xkb/rules/evdev.lst"
        printErrors: false
        onLoaded: root.layouts = Lists.xkbLayouts(text()).sort((a, b) => a.name.localeCompare(b.name))
    }
}
