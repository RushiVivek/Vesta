pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import "lib/launcher.js" as L

// Starting things for the launcher: apps and their actions (terminal apps
// inside a terminal), a web search, a typed command in a terminal. Started
// detached, so restarting the shell doesn't take them down.
//
// Test hook, so no test starts anything real:
//   VESTA_LAUNCH_COMMAND  runs (through sh -c) instead of every launch, with
//                         the command line as its arguments ("$@")
Singleton {
    id: root

    readonly property string testLaunch: Quickshell.env("VESTA_LAUNCH_COMMAND") ?? ""

    // xdg-terminal-exec when installed, else $TERMINAL, else kitty.
    property string terminal: Quickshell.env("TERMINAL") || "kitty"
    Process {
        running: true
        command: ["sh", "-c", "command -v xdg-terminal-exec"]
        onExited: code => {
            if (code === 0)
                root.terminal = "xdg-terminal-exec";
        }
    }

    function run(argv, workingDirectory) {
        if (testLaunch !== "")
            Quickshell.execDetached(L.hookArgv(testLaunch, argv));
        else
            Quickshell.execDetached({ command: argv, workingDirectory: workingDirectory ?? "" });
    }

    function start(command, inTerminal: bool, workingDirectory) {
        run(inTerminal ? L.terminalArgv(terminal, command) : command, workingDirectory);
    }

    function launch(entry) {
        LaunchHistory.use("app:" + entry.id);
        start(entry.command, entry.runInTerminal, entry.workingDirectory);
    }

    // An app's desktop-file action ("New private window"); counts as using the app.
    function launchAction(entry, action) {
        LaunchHistory.use("app:" + entry.id);
        start(action.command, entry.runInTerminal, entry.workingDirectory);
    }

    function runInTerminal(text: string) {
        run(L.terminalArgv(terminal, L.shellInTerminal(text)));
    }

    // The browser often only adds a tab to a window it already has, and
    // can't show that window itself (Hyprland marks it urgent instead), so
    // it's brought forward (AppFocus.showOpened).
    function webSearch(text: string) {
        run(["xdg-open", L.searchUrl(text)]);
        browserQuery.running = true;
    }

    Process {
        id: browserQuery
        command: ["xdg-mime", "query", "default", "x-scheme-handler/https"]
        stdout: StdioCollector {
            onStreamFinished: {
                const id = text.trim().replace(/\.desktop$/, "");
                const entry = id !== "" ? DesktopEntries.byId(id) : null;
                AppFocus.showOpened(id, L.programName(entry?.command ?? []));
            }
        }
    }
}
