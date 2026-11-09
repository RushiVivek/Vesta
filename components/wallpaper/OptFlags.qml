import QtQuick
import qs.core

// A settings row of on/off buttons kept as a string of 0 and 1 ("101").
// `model` is [{ name, locked }]; a locked one can't be turned on, and the
// last one on can't be turned off.
Row {
    id: root

    property string label
    property var model: []
    property string bits
    signal changed(string bits)

    spacing: 16
    height: 34

    Text {
        width: 190
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        elide: Text.ElideRight
    }

    Row {
        spacing: 4

        Repeater {
            model: root.model

            PillButton {
                required property var modelData
                required property int index
                readonly property bool lit: root.bits.charAt(index) === "1"
                label: modelData.name
                activeFocusOnTab: true
                active: lit
                enabled: lit ? root.bits.split("1").length > 2 : !modelData.locked
                onClicked: {
                    const b = root.bits.split("");
                    b[index] = lit ? "0" : "1";
                    root.changed(b.join(""));
                }
            }
        }
    }
}
