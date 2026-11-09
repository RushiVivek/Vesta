import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/specials.js" as S

// The background-apps menu (SUPER+Z): the apps from Settings, a dot on the
// running ones. Picking one shows its special workspace, starting the app
// first if needed (Specials.pick). Up/Down, Enter, 1-9, Esc, or the mouse.
PanelWindow {
    id: root

    // Open (SpecialsPanel.menu), and holding the keyboard once any panel it
    // closed has gone (`waiting`).
    readonly property bool open: SpecialsPanel.menu
    property bool waiting: false
    readonly property bool grabbing: open && !waiting
    property string monitorName: ""
    property int index: 0

    readonly property var apps: Specials.apps

    // SUPER+Z: closes the menu, hides a background app showing here, or
    // opens the menu.
    function menuKey() {
        const monitor = Hyprland.focusedMonitor?.name ?? "";
        const shown = Specials.shownOn(monitor);
        const act = S.menuKeyAction(open, shown, apps);
        if (act === "close")
            close();
        else if (act === "hide")
            Specials.toggle(shown);
        else
            show(monitor);
    }

    function show(monitor: string) {
        monitorName = monitor;
        index = 0;
        waiting = SpecialsPanel.claim("menu");
        if (waiting)
            settle.restart();
        else
            grab();
    }

    function grab() {
        waiting = false;
        keys.forceActiveFocus();
    }

    Timer {
        id: settle
        interval: LauncherPanel.settleMs
        onTriggered: {
            if (root.open)
                root.grab();
        }
    }

    function close() {
        settle.stop();
        waiting = false;
        if (open)
            SpecialsPanel.close();
    }

    // Runs once the keyboard has been let go: Hyprland hands focus back to
    // the window that had it, which would undo a switch (or take the
    // keyboard from Settings) asked for before.
    property var pending: null

    function closeThen(act) {
        pending = act;
        close();
        released.restart();
    }

    function pick(i: int) {
        if (apps.length === 0) {
            closeThen(() => SettingsPanel.show("specials"));
            return;
        }
        if (i < 0 || i >= apps.length)
            return;
        const name = apps[i].name;
        closeThen(() => Specials.pick(name));
    }

    Timer {
        id: released
        interval: 60
        onTriggered: {
            const act = root.pending;
            root.pending = null;
            if (act)
                act();
        }
    }

    function running(app): bool {
        return Windows.list.some(w => S.appFor(w, [app]) !== null);
    }

    function key(event) {
        event.accepted = true;
        const count = Math.max(1, apps.length);
        if (event.key === Qt.Key_Escape)
            close();
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
            index = (index + 1) % count;
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
            index = (index - 1 + count) % count;
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
            pick(index);
        else if (event.key >= Qt.Key_1 && event.key <= Qt.Key_9)
            pick(event.key - Qt.Key_1);
        else
            event.accepted = false;
    }

    // ── the window ──

    screen: Quickshell.screens.find(s => s.name === root.monitorName) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vesta-specials-menu"
    WlrLayershell.keyboardFocus: root.grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Linger {
        id: linger
        when: root.grabbing
        duration: Math.ceil(160 / Math.max(0.5, Math.min(2, Settings.motionSpeed)))
    }

    // A click outside the card closes it.
    MouseArea {
        anchors.fill: parent
        enabled: root.grabbing
        onClicked: root.close()
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => root.key(event)

        ModeSurface {
            anchors.centerIn: parent
            width: body.width
            height: body.height
            kind: "panel"
            shown: root.grabbing

            ModeFrame {
                id: body
                role: "panel"
                // The frame's inset keeps the rows clear of a mode's shadow.
                width: 320 + inset
                height: list.height + 24 + inset
                radius: Theme.radius
                color: Theme.base
                borderWidth: 1
                borderColor: Theme.overlay

                // Clicks on the card don't reach the close-on-click area.
                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: list
                    x: 12
                    y: 12
                    width: parent.width - 24 - body.inset

                    Text {
                        visible: root.apps.length === 0
                        width: parent.width
                        height: 40
                        verticalAlignment: Text.AlignVCenter
                        horizontalAlignment: Text.AlignHCenter
                        text: "No background apps — add them in Settings"
                        color: Theme.subtext
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(13)

                        MouseArea {
                            anchors.fill: parent
                            onClicked: root.pick(0)
                        }
                    }

                    Repeater {
                        model: root.apps

                        ModeFrame {
                            id: rowItem
                            role: "control"
                            active: selected
                            required property var modelData
                            required property int index
                            readonly property bool selected: index === root.index
                            width: list.width
                            height: 40
                            radius: Theme.radius - 3
                            color: selected ? Theme.overlay : "transparent"
                            borderWidth: selected ? 2 : 0
                            borderColor: Theme.accent

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 14
                                    text: rowItem.index < 9 ? String(rowItem.index + 1) : ""
                                    color: rowItem.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.body(12)
                                    font.capitalization: rowItem.capitalization
                                    font.weight: rowItem.strong ? Font.ExtraBold : Font.Normal
                                }

                                Image {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 22
                                    height: 22
                                    sourceSize.width: 44
                                    sourceSize.height: 44
                                    source: {
                                        const c = rowItem.modelData.class;
                                        const entry = DesktopEntries.heuristicLookup(c);
                                        return Quickshell.iconPath(entry?.icon ?? c.toLowerCase(), "application-x-executable");
                                    }
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 14 - 22 - 8 - parent.spacing * 3
                                    text: rowItem.modelData.name
                                    elide: Text.ElideRight
                                    color: rowItem.selected ? rowItem.foreground : rowItem.muted
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.body(13)
                                    font.capitalization: rowItem.capitalization
                                    font.weight: rowItem.strong ? Font.ExtraBold : Font.Normal
                                }

                                // Running.
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 8
                                    height: 8
                                    radius: Theme.corner(4)
                                    color: Theme.accent
                                    opacity: root.running(rowItem.modelData) ? 1 : 0
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onEntered: root.index = rowItem.index
                                onClicked: root.pick(rowItem.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
