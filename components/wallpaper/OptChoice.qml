import QtQuick
import qs.core

// A settings row: a label and a few buttons, one of them chosen.
// `model` is [{ id, name }].
Row {
    id: root

    property string label
    property var model: []
    property string current
    signal picked(string id)

    spacing: 16
    height: Math.max(34, flow.height)

    Text {
        width: 190
        height: 34
        verticalAlignment: Text.AlignVCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        elide: Text.ElideRight
    }

    Flow {
        id: flow
        width: root.width - 206
        spacing: 4

        Repeater {
            model: root.model

            PillButton {
                required property var modelData
                label: modelData.name
                activeFocusOnTab: true
                active: root.current === modelData.id
                onClicked: root.picked(modelData.id)
            }
        }
    }
}
