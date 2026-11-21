import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services
import "../../services/lib/hotcorners.js" as H

// One hot corner of one screen: a 2x2 px surface that runs the corner's
// action when the pointer touches it. Tiny, with no exclusive zone and no
// keyboard, so it never moves the bar or windows and never takes input
// meant for anything else.
PanelWindow {
    id: root

    // "topLeft", "topRight", "bottomLeft" or "bottomRight".
    required property string corner

    // Read only through normalizeCorners, so a bad setting means "none".
    readonly property var setting: H.normalizeCorners(Settings.hotCorners)[corner]

    // False after firing, until the pointer has left the corner: resting in
    // it must not repeat the action.
    property bool armed: true

    anchors {
        top: corner.startsWith("top")
        bottom: corner.startsWith("bottom")
        left: corner.endsWith("Left")
        right: corner.endsWith("Right")
    }
    implicitWidth: 2
    implicitHeight: 2
    // Without this the corner sits inside the bar's reserved strip, not at the
    // screen edge.
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vesta-hotcorner"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // A fullscreen window owns the screen, corners included. A maximized one
    // (Super+F) doesn't, though Hyprland's hasFullscreen counts it too.
    function fullscreen(): bool {
        const ws = Hyprland.monitorFor(screen)?.activeWorkspace;
        if (!(ws?.hasFullscreen ?? false))
            return false;
        return Windows.list.some(w => w.workspace === ws.id && w.fullscreen === 2);
    }

    // Inside a Lua double-quoted string.
    function luaQuote(s: string): string {
        return '"' + s.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/[\r\n]+/g, " ") + '"';
    }

    function run() {
        const a = setting.action;
        // The views belong to the overview component; without it there is no
        // window to show them, so leave the view unset.
        const hasOverview = Registry.components.indexOf("overview") >= 0;
        if (a === "focus" || a === "grid") {
            if (hasOverview)
                OverviewPanel.toggle(a);
        } else if (a === "special") {
            Hypr.dispatch("hl.dsp.workspace.toggle_special(" + luaQuote(setting.arg) + ")");
        } else if (a === "app") {
            AppFocus.raise(setting.arg);
        } else if (a === "command") {
            Quickshell.execDetached(["sh", "-c", setting.arg]);
        }
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        // Never takes clicks: they go to whatever is beneath.
        acceptedButtons: Qt.NoButton
        onEntered: {
            rearm.stop();
            if (!root.armed || root.setting.action === "none" || root.fullscreen())
                return;
            root.armed = false;
            root.run();
        }
        onExited: rearm.restart()
    }

    // Armed again only once the pointer has really been away: when a view
    // opens or closes over a resting pointer, the compositor sends a quick
    // leave and enter to the corner, which must not count as a new touch.
    Timer {
        id: rearm
        interval: 300
        onTriggered: root.armed = true
    }
}
