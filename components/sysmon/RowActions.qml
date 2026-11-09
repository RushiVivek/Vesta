import QtQuick
import qs.core

// The two buttons at the right end of a hovered or selected row: close
// (asks the app to quit) and force kill. A protected row shows "Protected"
// in their place; a button with nothing to act on is dimmed.
Row {
    id: root

    property bool canClose: true
    property bool canForce: true
    signal kill(bool force)

    spacing: 4

    Text {
        anchors.verticalCenter: parent.verticalCenter
        visible: !root.canClose && !root.canForce
        text: "Protected"
        color: Theme.subtext
        font.family: Theme.fontFamily
        font.pixelSize: 11
    }

    Repeater {
        model: [{ glyph: "󰅖", force: false }, { glyph: "󰚌", force: true }]

        Rectangle {
            required property var modelData
            readonly property bool enabled: modelData.force ? root.canForce : root.canClose

            visible: root.canClose || root.canForce
            width: 26
            height: 26
            radius: Theme.corner(13)
            color: mouse.containsMouse && enabled ? (modelData.force ? Theme.urgent : Theme.overlay) : "transparent"
            opacity: enabled ? 1 : 0.35

            Text {
                anchors.centerIn: parent
                text: parent.modelData.glyph
                color: mouse.containsMouse && parent.enabled && parent.modelData.force ? Theme.base : Theme.text
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: parent.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: if (parent.enabled)
                    root.kill(parent.modelData.force)
            }
        }
    }
}
