import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/settingspages.js" as SP

// The Settings window: a sidebar of pages on the left, the chosen page on the
// right. Closes on Esc or a click anywhere else. Named SettingsWindow because
// Window is a QtQuick type.
PanelWindow {
    id: root

    // The pages, from the list the launcher reads too (a new page is one
    // line in services/lib/settingspages.js; its file sits next to this
    // one). `shown` is false when what it needs isn't installed.
    readonly property var pages: {
        const shown = SP.shown(Registry.components).map(p => p.id);
        return SP.PAGES.map(p => Object.assign({}, p, { icon: String.fromCodePoint(p.icon), shown: shown.includes(p.id) }));
    }
    // The page asked for, or Look when there is no such page (or it's hidden).
    readonly property var page: pages.find(p => p.id === SettingsPanel.page && p.shown && p.file !== "") ?? pages[0]

    // A sidebar entry: a page, or (Wallpaper) the picker's own settings.
    function pick(id: string) {
        if (id === "wallpaper") {
            SettingsPanel.close();
            WallpaperPanel.show("settings");
        } else {
            SettingsPanel.page = id;
        }
    }

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    // Stays mapped a moment after closing so the mode's exit animation plays.
    visible: linger.active
    // Anchored to no edge, the layer shell centres the window on the output.
    implicitWidth: 760
    implicitHeight: 520
    WlrLayershell.namespace: "vesta-settings"
    WlrLayershell.keyboardFocus: SettingsPanel.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: SettingsPanel.open
    }

    // A click outside the window clears the grab: "click outside to close".
    // Off while "Keep these settings?" holds the keyboard: that overlay
    // taking focus would otherwise count as a click outside.
    HyprlandFocusGrab {
        windows: [root]
        active: SettingsPanel.open && !Displays.confirming
        onCleared: {
            if (!Displays.confirming)
                SettingsPanel.close();
        }
    }

    ModeSurface {
        anchors.fill: parent
        kind: "window"
        shown: SettingsPanel.open

        ModeFrame {
            id: body
            role: "panel"
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay
            focus: true
            // While a display change waits for Keep, Esc reverts it instead.
            Keys.onEscapePressed: Displays.confirming ? Displays.revert() : SettingsPanel.close()

            // Tab moves through the sidebar and the page's controls. When the
            // control holding the keyboard goes (its page changed, a weather
            // result was picked, an app removed) the focus would go with it
            // and Esc and Tab would stop working: take it back, as on open.
            readonly property Item focusItem: Window.activeFocusItem
            function holds(item: Item): bool {
                for (let p = item; p; p = p.parent)
                    if (p === body)
                        return true;
                return false;
            }
            onFocusItemChanged: {
                if (SettingsPanel.open && !holds(focusItem))
                    Qt.callLater(() => {
                        if (SettingsPanel.open && !holds(Window.activeFocusItem))
                            body.forceActiveFocus();
                    });
            }
            Connections {
                target: SettingsPanel
                function onOpenChanged() {
                    if (SettingsPanel.open)
                        body.forceActiveFocus();
                }
            }

            Sidebar {
                id: sidebar
                x: 14
                y: 14
                width: 170
                entries: root.pages
                current: root.page.id
                onPicked: id => root.pick(id)
            }

            Rectangle {
                id: divider
                anchors.left: sidebar.right
                anchors.leftMargin: 14
                y: 14
                width: 1
                height: parent.height - 28
                color: Theme.surface
            }

            Loader {
                anchors.left: divider.right
                anchors.leftMargin: 20
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.top: parent.top
                anchors.topMargin: 16
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 14
                source: root.page.file
            }
        }
    }
}
