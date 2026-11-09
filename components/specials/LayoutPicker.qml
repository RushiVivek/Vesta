import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.core
import "../../services/lib/specials.js" as S

// The layout picker's window and drawing; what it does is LayoutControl. The
// window maps at once, see-through, only to take the keyboard and hear the
// keys being let go; the strip is drawn only if they're still held 150 ms
// later, so a quick tap changes the layout without anything showing.
PanelWindow {
    id: root

    property bool showing: false

    function next() {
        control.next();
    }
    function back() {
        control.back();
    }

    LayoutControl {
        id: control
        onStarted: {
            keys.forceActiveFocus();
            delay.restart();
        }
        onOpenChanged: {
            if (!open) {
                delay.stop();
                root.showing = false;
            }
        }
    }

    Timer {
        id: delay
        interval: 150
        onTriggered: root.showing = control.open
    }

    screen: Quickshell.screens.find(s => s.name === control.monitorName) ?? Quickshell.screens[0]
    visible: linger.active
    anchors.top: true
    anchors.bottom: true
    anchors.left: true
    anchors.right: true
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vesta-layouts"
    WlrLayershell.keyboardFocus: control.grabbing ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // Clickable once drawn: a layout applies it, anywhere else cancels.
    // Before that it's see-through to clicks.
    mask: root.showing ? null : noInput
    Region {
        id: noInput
    }

    Linger {
        id: linger
        when: control.grabbing
        duration: Math.ceil(160 / Math.max(0.5, Math.min(2, Settings.motionSpeed)))
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => control.key(event)
        Keys.onReleased: event => control.keyReleased(event)

        MouseArea {
            anchors.fill: parent
            enabled: root.showing
            onClicked: control.cancel()
        }

        ModeSurface {
            anchors.centerIn: parent
            width: body.width
            height: body.height
            kind: "panel"
            shown: root.showing

            ModeFrame {
                id: body
                role: "panel"
                // The frame's inset keeps the strip clear of a mode's shadow.
                width: strip.width + 24 + inset
                height: strip.height + 24 + inset
                radius: Theme.radius
                color: Theme.base
                borderWidth: 1
                borderColor: Theme.overlay

                // A click on the card but between layouts does nothing.
                MouseArea {
                    anchors.fill: parent
                }

                Row {
                    id: strip
                    x: 12
                    y: 12
                    spacing: 6

                    Repeater {
                        model: S.LAYOUTS

                        Rectangle {
                            required property string modelData
                            required property int index
                            readonly property bool selected: index === control.index
                            width: 110
                            height: 40
                            radius: Theme.radius - 3
                            color: selected ? Theme.overlay : "transparent"
                            border.width: selected ? 2 : 0
                            border.color: Theme.accent

                            MouseArea {
                                anchors.fill: parent
                                onClicked: {
                                    control.index = parent.index;
                                    control.release();
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData.charAt(0).toUpperCase() + parent.modelData.slice(1)
                                color: parent.selected ? Theme.text : Theme.subtext
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.body(13)
                            }
                        }
                    }
                }
            }
        }
    }
}
