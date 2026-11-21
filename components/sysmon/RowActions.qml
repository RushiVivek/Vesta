import QtQuick
import qs.core

// The two buttons at the right end of a hovered or selected row: close
// (asks the app to quit) and force kill. A protected row shows "Protected"
// in their place; a button with nothing to act on is dimmed. The row passes
// the colours that read on it (a mode may draw the row as a light box).
Row {
    id: root

    property bool canClose: true
    property bool canForce: true
    property color textColor: Theme.text
    property color mutedColor: Theme.subtext
    signal kill(bool force)

    spacing: 4

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.canClose && !root.canForce
        text: "Protected"
        color: root.mutedColor
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(11)
    }

    Repeater {
        model: [{ glyph: "󰅖", force: false }, { glyph: "󰚌", force: true }]

        ModeFrame {
            role: "control"
            id: action
            borderWidth: 0
            required property var modelData
            readonly property bool enabled: modelData.force ? root.canForce : root.canClose
            readonly property bool danger: modelData.force && enabled && mouse.containsMouse

            visible: root.canClose || root.canForce
            width: 26
            height: 26
            radius: Theme.corner(13)
            color: mouse.containsMouse && enabled ? (modelData.force ? Theme.urgent : Theme.overlay) : "transparent"
            urgent: danger
            textColor: danger ? Theme.base : root.textColor
            opacity: enabled ? 1 : 0.35

            Text {
                anchors.centerIn: parent
                text: action.modelData.glyph
                color: action.foreground
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: action.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (action.enabled)
                    root.kill(action.modelData.force)
            }
        }
    }
}
