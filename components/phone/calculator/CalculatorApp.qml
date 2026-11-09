import QtQuick
import qs.core
import qs.services
import "../../../services/lib/calc.js" as C

// The Calculator: this session's answers at the top (tap one to use its
// sum again), the sum being typed with its answer as you go, and a keypad.
// Typing works too: digits, + - * / x %, brackets, Backspace, Enter or = for
// the answer, Delete to clear.
Item {
    id: root

    readonly property string keyHints: "Type to calculate · Enter = · Del clear"

    readonly property var keys: ["C", "⌫", "(", ")",
        "7", "8", "9", "÷",
        "4", "5", "6", "×",
        "1", "2", "3", "−",
        "0", ".", "%", "+"]

    function handleKey(event: var): bool {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            Calculator.press("=");
            return true;
        }
        if (event.key === Qt.Key_Backspace) {
            Calculator.press("⌫");
            return true;
        }
        if (event.key === Qt.Key_Delete) {
            Calculator.press("C");
            return true;
        }
        const map = { "*": "×", "x": "×", "X": "×", "/": "÷", "-": "−", "=": "=" };
        const t = event.text;
        if (t.length === 1 && (/[0-9.+%()e]/.test(t) || map[t] !== undefined)) {
            Calculator.press(map[t] ?? t);
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.55)
    }

    Column {
        id: pad
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 16
        spacing: 10

        readonly property real keyW: (width - 3 * 10) / 4

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignRight
            text: C.pretty(Calculator.expr) || "0"
            textFormat: Text.PlainText
            wrapMode: Text.WrapAnywhere
            maximumLineCount: 3
            color: "white"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(Calculator.expr.length > 14 ? 26 : 38)
        }
        Text {
            width: parent.width
            height: 24
            horizontalAlignment: Text.AlignRight
            readonly property var r: Calculator.result
            text: r.ok ? (C.format(r.value) !== Calculator.expr ? "= " + C.format(r.value) : "") : r.error
            color: r.ok ? Qt.rgba(1, 1, 1, 0.6) : Theme.urgent
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(18)
        }

        Grid {
            columns: 4
            spacing: 10

            Repeater {
                model: root.keys

                Key {
                    required property string modelData
                    label: modelData
                    tone: /[0-9.]/.test(modelData) ? "digit" : modelData === "C" || modelData === "⌫" ? "edit" : "op"
                }
            }
        }
        Key {
            width: parent.width
            label: "="
            tone: "equals"
        }
    }

    // Earlier answers, newest at the bottom next to the sum.
    ListView {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: pad.top
        anchors.margins: 16
        clip: true
        verticalLayoutDirection: ListView.BottomToTop
        spacing: 2
        model: Calculator.history

        delegate: Item {
            required property var modelData
            required property int index
            width: ListView.view.width
            height: 40

            Rectangle {
                anchors.fill: parent
                radius: 10
                color: tap.containsMouse ? Qt.rgba(1, 1, 1, 0.1) : "transparent"
            }
            Column {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    anchors.right: parent.right
                    text: C.pretty(modelData.expr)
                    textFormat: Text.PlainText
                    color: Qt.rgba(1, 1, 1, 0.5)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(12)
                }
                Text {
                    anchors.right: parent.right
                    text: "= " + modelData.result
                    textFormat: Text.PlainText
                    color: Qt.rgba(1, 1, 1, 0.8)
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(15)
                }
            }
            MouseArea {
                id: tap
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Calculator.reuse(index)
            }
        }
    }

    // One keypad key: digits plain, operators tinted, = in the accent colour.
    component Key: ModeFrame {
        id: key
        property string label
        property string tone: "digit"
        role: "control"
        filled: tone === "equals"
        width: pad.keyW
        height: 52
        radius: 16
        borderWidth: 0
        textColor: tone === "equals" ? Theme.onAccent : "white"
        color: tone === "equals" ? Theme.accent
            : tone === "op" ? Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.28 : 0.2)
            : tone === "edit" ? Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.2 : 0.14)
            : Qt.rgba(1, 1, 1, mouse.containsMouse ? 0.16 : 0.08)
        scale: mouse.pressed ? 0.95 : 1

        Text {
            anchors.centerIn: parent
            text: key.label
            color: key.tone === "op" ? key.emphasis : key.foreground
            font.family: Theme.fontFamily
            font.pixelSize: Theme.body(22)
            font.weight: key.strong ? Font.ExtraBold : Font.DemiBold
        }
        MouseArea {
            id: mouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Calculator.press(key.label)
        }
    }
}
