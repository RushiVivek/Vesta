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
//   VESTA_LAUNCH_COMMAND  runs (through sh -c) with the command line appended
//                         instead of every launch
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
            Quickshell.execDetached(["sh", "-c", testLaunch + " " + argv.join(" ")]);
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

    function webSearch(text: string) {
        run(["xdg-open", L.searchUrl(text)]);
    }
}
