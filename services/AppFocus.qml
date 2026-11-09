pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.core
import "lib/notifs.js" as N

// Brings a notification's app forward when it's clicked, and Hyprland
// switches to its workspace. Apps can't focus themselves on Wayland without
// an activation token, which a notification click doesn't give them: when
// one tries, Hyprland only marks that window urgent. So after a click:
//   1. the window that turns urgent within a moment is focused (the exact
//      one, e.g. the kitty window that sent it among several);
//   2. else the most recently used window of that app;
//   3. else the app is started from its desktop entry, if it named one.
Singleton {
    id: root

    // What the last click asked for, while waiting to see a window turn urgent.
    property string desktopEntry: ""
    property string appName: ""
    // Step 3 (starting the app) is skipped for something Vesta has just
    // asked another program to open (a web search through xdg-open): it
    // starts the app itself if it isn't running.
    property bool startIfNone: true

    function bringForward(entry: string, app: string) {
        desktopEntry = entry ?? "";
        appName = app ?? "";
        startIfNone = true;
        waiting.restart();
    }

    // The same, for an app just asked to open something (it may only add a
    // tab to a window it already has, without being allowed to show it):
    // never starts it.
    function showOpened(entry: string, app: string) {
        desktopEntry = entry ?? "";
        appName = app ?? "";
        startIfNone = false;
        waiting.restart();
    }

    // From a hot corner: the same lookup as after a click, right away (there
    // is no notification to wait on an urgent window for).
    function raise(entry: string) {
        desktopEntry = entry ?? "";
        appName = entry ?? "";
        clients.running = true;
    }

    function focus(address: string) {
        Hypr.dispatch('hl.dsp.focus({ window = "address:' + address + '" })');
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (!waiting.running || event.name !== "urgent")
                return;
            const address = N.windowAddress(event.data);
            if (address === "")
                return;
            waiting.stop();
            root.focus(address);
        }
    }

    // Long enough for an app to answer the click and ask to be shown.
    Timer {
        id: waiting
        interval: 800
        onTriggered: clients.running = true
    }

    Process {
        id: clients
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try {
                    list = JSON.parse(text);
                } catch (e) {}
                const address = N.appWindow(list, root.desktopEntry, root.appName);
                if (address !== "") {
                    root.focus(address);
                    return;
                }
                if (!root.startIfNone)
                    return;
                const entry = root.desktopEntry !== "" ? DesktopEntries.byId(root.desktopEntry) : null;
                if (entry)
                    entry.execute();
            }
        }
    }
}
