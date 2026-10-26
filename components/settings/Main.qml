import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Settings: the window, the displays' "Keep these settings?" overlay, and
// commands for keybinds:
//   qs -c vesta ipc call settings toggle
//   qs -c vesta ipc call settings open power
Scope {
    // Singletons start on first use, and NightLight is otherwise only used
    // by a page that may never open: started here so a saved night light and
    // its schedule apply from startup.
    readonly property var nightLight: NightLight

    SettingsWindow {}
    ConfirmDisplays {}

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
