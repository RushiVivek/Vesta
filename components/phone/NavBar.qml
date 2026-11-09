import QtQuick
import qs.core
import qs.services

// The phone's navigation bar: back (like Esc), home, pin / unpin, settings
// (Settings → Phone), and, while docked, put away (like Shift+Esc).
Item {
    id: root

    property bool docked: false

    height: 48

    // The mode may draw a strip behind the keys (Normal: none).
    ModeFrame {
        role: "strip"
        anchors.fill: parent
        color: "transparent"
        borderWidth: 0
    }

    Row {
        anchors.centerIn: parent
        spacing: 28

        NavButton {
            glyph: 0xF004D // arrow-left
            tip: "Back (Esc)"
            onClicked: PhonePanel.back()
        }
        NavButton {
            // The mode's Home glyph (Normal: a circle outline).
            glyph: Mode.style("homeGlyph") ?? 0xF0766
            tip: "Home"
            onClicked: PhonePanel.goTo("home")
        }
        NavButton {
            glyph: root.docked ? 0xF0404 : 0xF0403 // pin-off : pin
            tip: root.docked ? "Unpin (Super+Shift+A)" : "Pin to the side (Super+Shift+A)"
            onClicked: PhonePanel.togglePin()
        }
        NavButton {
            glyph: 0xF0493 // cog
            tip: "Phone settings"
            onClicked: {
                // In the middle the phone holds the keyboard; it makes way.
                if (PhonePanel.centre)
                    PhonePanel.close();
                SettingsPanel.show("phone");
            }
        }
        NavButton {
            visible: root.docked
            glyph: 0xF0142 // chevron-right
            tip: "Put away (Shift+Esc)"
            onClicked: {
                // Putting away is something the phone does while it has
                // the keyboard; a click gives it the keyboard first.
                if (!PhonePanel.focused)
                    PhonePanel.focus();
                PhonePanel.hide();
            }
        }
    }
}
