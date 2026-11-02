import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The launcher: the spotlight bar and the app grid, and commands for
// keybinds (each toggles; the other form's key switches to it):
//   qs -c vesta ipc call launcher spotlight
//   qs -c vesta ipc call launcher grid
Scope {
    AppList {
        id: appList
    }
    Catalog {
        id: catalog
    }

    LauncherWindow {
        appList: appList
        catalog: catalog
    }

    IpcHandler {
        target: "launcher"

        function spotlight(): void {
            LauncherPanel.toggle("spotlight");
        }
        function grid(): void {
            LauncherPanel.toggle("grid");
        }
        function close(): void {
            LauncherPanel.close();
        }
    }
}
