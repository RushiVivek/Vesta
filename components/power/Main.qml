import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The power screen, and commands for keybinds:
//   qs -c vesta ipc call power toggle
Scope {
    PowerScreen {}

    IpcHandler {
        target: "power"

        function toggle(): void {
            PowerPanel.toggle();
        }
        function open(): void {
            PowerPanel.open = true;
        }
        function close(): void {
            PowerPanel.close();
        }
    }
}
