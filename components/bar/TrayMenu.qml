import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Wayland
import qs.core
import qs.services

// A tray app's menu, drawn by the shell in an overlay window rather than as
// the app's platform popup: that popup belongs to the bar's layer, under the
// overlay ones (the system monitor), and it ignores the mode. Opens below
// the icon (above it with the bar at the bottom); a submenu replaces the
// list, with a Back row. Picking an entry or clicking anywhere else closes.
//
// Made afresh for each opening (Tray's LazyLoader): Hyprland stacks windows
// of one layer in the order they were made, so a new one sits over the
// system monitor. It's in the system monitor's click-through list while it
// lives, so using it doesn't close that.
PanelWindow {
    id: root

    // The menu shown (a SystemTrayItem's `menu`).
    required property var menu
    // Where it hangs from: x of the icon's centre, in screen coordinates.
    required property real anchorX
    // Submenus opened on the way down, last one shown.
    property var stack: []

    signal dismissed

    function close() {
        dismissed();
    }

    onMenuChanged: stack = []
    Component.onCompleted: SysmonPanel.passWindows = SysmonPanel.passWindows.concat([root])
    Component.onDestruction: SysmonPanel.passWindows = SysmonPanel.passWindows.filter(w => w !== root)

    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "vesta-traymenu"
    WlrLayershell.layer: WlrLayer.Overlay
    // Never the keyboard: a panel underneath (the system monitor) keeps it.
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    readonly property bool atBottom: Settings.barPosition === "bottom"

    // One opener per level, each holding its menu open: a menu let go of
    // drops its entries, so a submenu opened from a released parent is
    // empty. Three levels down at most.
    QsMenuOpener {
        id: level0
        menu: root.menu
    }
    QsMenuOpener {
        id: level1
        menu: root.stack[0] ?? null
    }
    QsMenuOpener {
        id: level2
        menu: root.stack[1] ?? null
    }
    QsMenuOpener {
        id: level3
        menu: root.stack[2] ?? null
    }
    readonly property var shown: [level0, level1, level2, level3][stack.length].children

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        onClicked: root.close()
    }

    ModeFrame {
        id: panel
        role: "panel"
        borderWidth: 1
        borderColor: Theme.overlay
        color: Theme.base
        radius: Theme.radius
        width: 260 + inset
        height: list.implicitHeight + 12 + inset
        x: Math.max(Theme.spacing, Math.min(root.anchorX - width / 2, root.width - width - Theme.spacing))
        // Flush against the bar.
        y: root.atBottom ? root.height - Theme.barHeight - height : Theme.barHeight

        // Clicks inside don't reach the catcher behind.
        MouseArea {
            anchors.fill: parent
        }

        Column {
            id: list
            x: 6
            y: 6
            width: parent.width - 12 - panel.inset

            Entry {
                visible: root.stack.length > 0
                label: "‹  Back"
                onPicked: root.stack = root.stack.slice(0, -1)
            }

            Repeater {
                model: root.shown

                Item {
                    id: slot
                    required property var modelData
                    width: list.width
                    height: modelData.isSeparator ? 9 : entry.height

                    Rectangle {
                        visible: slot.modelData.isSeparator
                        anchors.verticalCenter: parent.verticalCenter
                        x: 8
                        width: parent.width - 16
                        height: 1
                        color: panel.muted
                        opacity: 0.4
                    }

                    Entry {
                        id: entry
                        visible: !slot.modelData.isSeparator
                        label: slot.modelData.text ?? ""
                        icon: slot.modelData.icon ?? ""
                        usable: slot.modelData.enabled
                        checkable: slot.modelData.buttonType !== QsMenuButtonType.None
                        checked: slot.modelData.checkState === Qt.Checked
                        more: slot.modelData.hasChildren && root.stack.length < 3
                        onPicked: {
                            if (slot.modelData.hasChildren && root.stack.length < 3) {
                                root.stack = root.stack.concat([slot.modelData]);
                            } else {
                                slot.modelData.triggered();
                                root.close();
                            }
                        }
                    }
                }
            }
        }
    }

    // One row: an optional check mark and icon, the label, and › when it
    // opens a submenu.
    component Entry: ModeFrame {
        id: row
        property string label
        property string icon: ""
        property bool usable: true
        property bool checkable: false
        property bool checked: false
        property bool more: false
        signal picked

        role: "control"
        borderWidth: 0
        width: list.width
        height: 32
        radius: Theme.radius - 4
        active: hover.containsMouse && usable
        color: active ? Theme.surface : "transparent"
        opacity: usable ? 1 : 0.45

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.right: chevron.left
            anchors.rightMargin: 6
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            Text {
                visible: row.checkable
                anchors.verticalCenter: parent.verticalCenter
                text: row.checked ? "✓" : ""
                width: 12
                color: row.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }
            IconImage {
                visible: row.icon !== ""
                anchors.verticalCenter: parent.verticalCenter
                implicitSize: 16
                source: row.icon
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - x
                text: row.label.replace(/_(?!_)/g, "")
                elide: Text.ElideRight
                color: row.foreground
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
                font.capitalization: row.capitalization
                font.weight: row.strong ? Font.ExtraBold : Font.Normal
            }
        }
        Text {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: row.more ? "›" : ""
            color: row.muted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(15)
        }
        MouseArea {
            id: hover
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: row.usable ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: if (row.usable)
                row.picked()
        }
    }
}
