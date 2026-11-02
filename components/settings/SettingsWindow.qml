import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The Settings window: a sidebar of pages on the left, the chosen page on the
// right. Closes on Esc or a click anywhere else. Named SettingsWindow because
// Window is a QtQuick type.
PanelWindow {
    id: root

    // The pages. A new page is one line here: its file sits next to this one.
    // `shown` is false when what it needs isn't installed.
    readonly property var pages: [
        { id: "look", name: "Look", icon: String.fromCodePoint(0xF03D8), shown: true, file: "LookPage.qml" },
        { id: "bar", name: "Bar", icon: String.fromCodePoint(0xF0C9), shown: Registry.components.includes("bar"), file: "BarPage.qml" },
        { id: "notifications", name: "Notifications", icon: String.fromCodePoint(0xF009C), shown: Registry.components.includes("notifications"), file: "NotificationsPage.qml" },
        { id: "overview", name: "Overview", icon: String.fromCodePoint(0xF0570), shown: Registry.components.includes("overview") || Registry.components.includes("hotcorners"), file: "OverviewPage.qml" },
        { id: "displays", name: "Displays", icon: String.fromCodePoint(0xF0379), shown: true, file: "DisplaysPage.qml" },
        { id: "audio", name: "Audio", icon: String.fromCodePoint(0xF057E), shown: true, file: "AudioPage.qml" },
        // Read by the idle component and the power screen.
        { id: "power", name: "Power", icon: String.fromCodePoint(0xF0425), shown: Registry.components.includes("idle") || Registry.components.includes("power"), file: "PowerPage.qml" },
        { id: "nightlight", name: "Night light", icon: String.fromCodePoint(0xF0594), shown: true, file: "NightLightPage.qml" },
        { id: "keyboard", name: "Keyboard & touchpad", icon: String.fromCodePoint(0xF030C), shown: true, file: "KeyboardPage.qml" },
        // Not a page: picking it opens the wallpaper picker on its settings.
        { id: "wallpaper", name: "Wallpaper", icon: String.fromCodePoint(0xF02E9), shown: Registry.components.includes("wallpaper"), file: "" }
    ]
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
        kind: "panel"
        shown: SettingsPanel.open

        Rectangle {
            id: body
            anchors.fill: parent
            radius: Theme.radius
            color: Theme.base
            border.width: 1
            border.color: Theme.overlay
            focus: true
            // While a display change waits for Keep, Esc reverts it instead.
            Keys.onEscapePressed: Displays.confirming ? Displays.revert() : SettingsPanel.close()

            // A text field takes the focus, and when its page goes the focus
            // would go with it and Esc would stop working. Take it back on
            // every open and page change.
            Connections {
                target: SettingsPanel
                function onOpenChanged() {
                    if (SettingsPanel.open)
                        body.forceActiveFocus();
                }
                function onPageChanged() {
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
