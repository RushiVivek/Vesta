import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// Notifications: popups, the history panel, and commands for keybinds:
//   qs -c vesta ipc call notifications dismissLatest
Scope {
    Popups {}
    HistoryPanel {}

    // Living here (not in core) means the commands only exist when this
    // component is installed.
    IpcHandler {
        target: "notifications"

        function dismissLatest(): void {
            Notifs.dismissLatest();
        }
        // Like clicking the newest notification: its app comes forward.
        function invokeLatest(): void {
            Notifs.invokeLatest();
        }
        function toggleHistory(): void {
            Notifs.toggleHistory();
        }
        function toggleDnd(): void {
            Notifs.toggleDnd();
        }
        function clearHistory(): void {
            Notifs.clearHistory();
        }
    }
}
