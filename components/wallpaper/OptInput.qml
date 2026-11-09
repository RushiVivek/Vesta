import QtQuick
import qs.core

// A one-line text box for the settings view. `value` is what is saved; the
// text is committed on Enter or when focus leaves, and then shows `value`
// again, so a refused or cleaned-up entry doesn't linger. `secret` masks it
// with a show/hide button.
ModeFrame {
    id: root
    role: "control"

    property string value
    property string placeholder
    property bool secret: false
    property bool shown: false
    property alias monospace: input.font.family
    // What is in the box now, committed or not.
    readonly property string typed: input.text.trim()
    signal committed(string text)

    function clear() {
        value = "";
        input.text = "";
    }

    implicitHeight: 34
    implicitWidth: 200
    radius: Theme.corner(height / 2)
    color: Qt.rgba(1, 1, 1, 0.05)
    borderWidth: 1
    borderColor: input.activeFocus ? Theme.accent : Qt.rgba(1, 1, 1, 0.08)

    // Whatever changes the value from outside shows, unless being typed in.
    onValueChanged: {
        if (!input.activeFocus)
            input.text = value;
    }

    TextInput {
        id: input
        // How the settings view knows Esc came from a field.
        readonly property bool settingsField: true
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: eye.visible ? eye.left : parent.right
        anchors.rightMargin: eye.visible ? 4 : 14
        anchors.verticalCenter: parent.verticalCenter
        clip: true
        text: root.value
        activeFocusOnTab: true
        echoMode: root.secret && !root.shown ? TextInput.Password : TextInput.Normal
        color: root.foreground
        selectionColor: Theme.accent
        selectedTextColor: Theme.onAccent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.body(13)
        // Long text shows from its start.
        onTextChanged: {
            if (!activeFocus)
                cursorPosition = 0;
        }
        onActiveFocusChanged: {
            if (!activeFocus)
                cursorPosition = 0;
        }
        onEditingFinished: {
            const t = text.trim();
            if (t !== root.value)
                root.committed(t);
            text = root.value;
        }
        // Esc throws away what was typed; the key goes on to the settings
        // view, which then takes the focus out of the field.
        Keys.onEscapePressed: event => {
            text = root.value;
            event.accepted = false;
        }

        Text {
            visible: input.text === ""
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: root.muted
            font: input.font
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        // Clicks go to the field; this only gives it the focus.
        onPressed: mouse => {
            input.forceActiveFocus();
            mouse.accepted = false;
        }
    }

    PillButton {
        id: eye
        visible: root.secret
        anchors.right: parent.right
        anchors.rightMargin: 3
        anchors.verticalCenter: parent.verticalCenter
        implicitHeight: 28
        activeFocusOnTab: true
        icon: String.fromCodePoint(root.shown ? 0xF06D1 : 0xF06D0)
        onClicked: root.shown = !root.shown
    }
}
