import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The phone, and commands for keybinds:
//   qs -c vesta ipc call phone toggle        (SUPER+A)
//   qs -c vesta ipc call phone open music    (straight into an app)
Scope {
    PhoneCentre {}
    PhoneDock {}

    IpcHandler {
        target: "phone"

        function toggle(): void {
            PhonePanel.toggle();
        }
        function open(app: string): void {
            PhonePanel.show(app);
        }
        function close(): void {
            PhonePanel.close();
        }
    }
}
