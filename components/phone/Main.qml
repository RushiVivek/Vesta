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
        // The phone's state, for checking what it thinks it's doing.
        function state(): string {
            return JSON.stringify({ centre: PhonePanel.centre, pinned: PhonePanel.pinned, hidden: PhonePanel.hidden,
                focused: PhonePanel.focused, waiting: PhonePanel.waiting, app: PhonePanel.app, monitor: PhonePanel.dockScreen });
        }
    }
}
