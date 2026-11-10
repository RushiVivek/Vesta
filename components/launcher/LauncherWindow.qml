import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The one window both launcher forms draw in, covering the focused monitor.
// One window, so Tab between the forms never swaps surfaces (a surface going
// away while another holds the keyboard hands it to the window underneath).
// A click outside the bar or the grid closes it, as does a click on another
// monitor.
PanelWindow {
    id: root

    required property AppList appList
    required property Catalog catalog

    readonly property bool open: LauncherPanel.showing

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: root.open
    }

    HyprlandFocusGrab {
        windows: [root]
        // Only once the keyboard is back: started on a window still mapped
        // from its exit, Hyprland clears it at once (and it closed again).
        active: root.open && spotlight.Window.active
        onCleared: LauncherPanel.close()
    }

    // Each opening, and each switch of form, puts the keys in that form's field.
    function focusForm() {
        if (LauncherPanel.view === "spotlight")
            spotlight.focusInput();
        else if (LauncherPanel.view === "grid")
            grid.focusInput();
    }
    onOpenChanged: if (open)
        focusForm()
    Connections {
        target: LauncherPanel
        function onViewChanged() {
            root.focusForm();
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: LauncherPanel.close()
    }

    Spotlight {
        id: spotlight
        anchors.fill: parent
        appList: root.appList
        catalog: root.catalog
        shown: root.open && LauncherPanel.view === "spotlight"
    }

    AppGrid {
        id: grid
        anchors.fill: parent
        appList: root.appList
        shown: root.open && LauncherPanel.view === "grid"
    }
}
