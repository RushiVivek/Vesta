import QtQuick
import Quickshell
import Quickshell.Io

// Commands other programs (keybinds, scripts) can send:
//   qs -c vesta ipc call mode set spiderman
Scope {
    IpcHandler {
        target: "mode"

        // Returns the active mode, so a refused switch is visible to the caller.
        function set(name: string): string {
            Mode.set(name);
            return Mode.current;
        }
        function get(): string {
            return Mode.current;
        }
        function list(): string {
            return Mode.names.join(",");
        }
    }

    // What the user's workspace binds run while a mode leads switches
    // (core/lead.lua): kind "focus" or "move", target a Hyprland workspace.
    IpcHandler {
        target: "workspace"

        function go(kind: string, target: string): void {
            WorkspaceLead.go(kind, target);
        }
    }
}
