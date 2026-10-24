import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Settings: the window, and commands for keybinds:
//   qs -c vesta ipc call settings toggle
//   qs -c vesta ipc call settings open power
Scope {
    SettingsWindow {}

    IpcHandler {
        target: "settings"

        function toggle(): void {
            SettingsPanel.toggle();
        }
        function open(page: string): void {
            SettingsPanel.show(page);
        }
        function close(): void {
            SettingsPanel.close();
        }
    }
}
