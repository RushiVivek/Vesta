import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets

// App tray icons. Left click opens the app; right click shows its menu.
Row {
    id: root

    // Menus open relative to a window, so the bar passes itself in.
    required property var barWindow
    spacing: 6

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
                            const pos = icon.mapToItem(null, 0, icon.height);
                            item.display(root.barWindow, pos.x, pos.y);
                        }
                    } else {
                        item.activate();
                    }
                }
            }
        }
    }
}
