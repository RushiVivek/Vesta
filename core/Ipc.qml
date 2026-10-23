import QtQuick
import Quickshell
import Quickshell.Io

// Commands other programs (keybinds, scripts) can send:
//   qs -c shells ipc call mode set spiderman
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
}
