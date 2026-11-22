import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

// App tray icons. Left click opens the app; right click shows its menu
// (TrayMenu: drawn by the shell, above any panel, the system monitor too).
Row {
    id: root

    // The bar's window: its screen is where menus open.
    required property var barWindow
    spacing: 6

    Component.onCompleted: SysmonPanel.passWindows = SysmonPanel.passWindows.concat([barWindow])
    Component.onDestruction: SysmonPanel.passWindows = SysmonPanel.passWindows.filter(w => w !== barWindow)

    // The open menu and the x it hangs from; null when closed.
    property var menuHandle: null
    property real menuX: 0

    LazyLoader {
        active: root.menuHandle !== null
        TrayMenu {
            screen: root.barWindow.screen
            menu: root.menuHandle
            anchorX: root.menuX
            onDismissed: root.menuHandle = null
        }
    }

    Repeater {
        model: SystemTray.items.values

        IconImage {
            id: icon

            required property var modelData
            implicitSize: 18
            anchors.verticalCenter: parent.verticalCenter
            source: modelData.icon

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    const item = icon.modelData;
                    if (mouse.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu) {
                            root.menuX = icon.mapToItem(null, icon.width / 2, 0).x;
                            root.menuHandle = item.menu;
                        }
                    } else {
                        item.activate();
                    }
                }
            }
        }
    }
}
