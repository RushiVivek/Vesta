import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// "Keep these settings?" on every monitor while a display change waits
// (Displays.confirming): Keep saves it, Revert, Esc or the countdown running
// out puts back what was there. The one on the focused monitor takes the
// keyboard: Enter keeps, Esc reverts. Plain on purpose (no mode choreography):
// it has to show up whatever the change did.
Variants {
    model: Quickshell.screens

    component Button: ModeFrame {
        id: button
        role: "control"
        active: primary
        textColor: primary ? Theme.onAccent : Theme.text
        borderWidth: 0
        property string label
        property bool primary
        signal clicked

        width: Math.max(96, buttonText.implicitWidth + 32)
        height: 34
        radius: Theme.radius - 3
        color: primary ? (buttonMouse.containsMouse ? Qt.lighter(Theme.accent, 1.1) : Theme.accent) : (buttonMouse.containsMouse ? Theme.overlay : Theme.surface)

        Text {
            id: buttonText
            anchors.centerIn: parent
            text: button.label
            color: button.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(13)
            font.weight: button.strong ? Font.ExtraBold : Font.DemiBold
            font.capitalization: button.capitalization
        }
        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }
    }

    PanelWindow {
        id: win

        required property var modelData
        readonly property bool focusedHere: (Hyprland.focusedMonitor?.name ?? Quickshell.screens[0]?.name) === modelData.name

        screen: modelData
        visible: Displays.confirming
        anchors.top: true
        anchors.bottom: true
        anchors.left: true
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "vesta-confirm"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: focusedHere ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        color: "transparent"

        // Dims the screen behind the question.
        ModeFrame {
            role: "scrim"
            radius: 0
            borderWidth: 0
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        ModeFrame {
            id: card
            role: "panel"
            anchors.centerIn: parent
            width: 360
            height: 150
            radius: Theme.radius
            color: Theme.base
            borderWidth: 1
            borderColor: Theme.overlay
            focus: true
            Keys.onEscapePressed: Displays.revert()
            Keys.onReturnPressed: Displays.keep()
            Keys.onEnterPressed: Displays.keep()

            ModeTitle {
                x: 20
                y: 18
                text: "Keep these settings?"
                pixelSize: 16
            }
            Text {
                x: 20
                y: 48
                text: "Reverting in " + Displays.secondsLeft + " s"
                color: Theme.subtext
                font.family: Theme.fontFamily
                font.pixelSize: Theme.body(13)
            }
            Row {
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 18
                spacing: Theme.spacing

                Button {
                    label: "Revert"
                    onClicked: Displays.revert()
                }
                Button {
                    label: "Keep"
                    primary: true
                    onClicked: Displays.keep()
                }
            }
        }

        // Each showing starts with the card holding the keys, as does a
        // window made for a screen that appears while one is shown.
        onVisibleChanged: if (visible)
            card.forceActiveFocus()
        Component.onCompleted: if (visible)
            card.forceActiveFocus()
    }
}
