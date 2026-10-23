import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Quick settings: the panel, and commands for keybinds:
//   qs -c vesta ipc call quicksettings toggle
Scope {
    Panel {}
    CaffeineInhibitor {}

    // Living here (not in services) means the commands only exist when this
    // component is installed.
    IpcHandler {
        target: "quicksettings"

        function toggle(): void {
            QuickSettings.toggle();
        }
        function open(): void {
            QuickSettings.show("main");
        }
        function close(): void {
            QuickSettings.close();
        }
    }
}
