import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The system monitor, and commands for keybinds:
//   qs -c vesta ipc call sysmon toggle
Scope {
    SysmonWindow {}

    IpcHandler {
        target: "sysmon"

        function toggle(): void {
            SysmonPanel.toggle();
        }
        function open(): void {
            SysmonPanel.show();
        }
        function close(): void {
            SysmonPanel.close();
        }
    }
}
