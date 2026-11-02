import QtQuick
import qs.core
import qs.services
import "../../services/lib/wallpaper.js" as W
import "music"
import "kdeconnect"

// The phone itself: a rounded frame with the wallpaper, a top row (back,
// put away, pin) and the home screen or the open app. Both windows (middle
// and docked) show one of these; what it shows lives in PhonePanel, so
// moving between them loses nothing.
//
// Esc goes back to the home screen, then lets go (docked) or closes (in the
// middle). Shift+Esc puts the docked phone away until the next SUPER+A.
Rectangle {
    id: root

    property bool docked: false
    // Whether its window is on screen. Off screen, no app is built, so
    // nothing keeps looking lyrics up or asking the player where it is.
    property bool live: true

    // Each app's screen, by PhonePanel.app name. `ready`: it can open;
    // `listed`: the home screen shows it (Phone only with a paired phone in
    // reach, but once open it stays, saying "Not reachable" if it drops).
    readonly property var apps: [
        { id: "music", name: "Music", glyph: 0xF075A, tint: "#e05a7a", screen: musicApp, ready: true, listed: true },
        { id: "kdeconnect", name: "Phone", glyph: 0xF011C, tint: "#4fc09a", screen: phoneApp,
            ready: KdeConnect.installed, listed: KdeConnect.available }
    ]

    function takeFocus() {
        keys.forceActiveFocus();
    }

    radius: 36
    color: Theme.base
    border.width: 3
    border.color: Qt.rgba(Theme.overlay.r, Theme.overlay.g, Theme.overlay.b, 0.9)
    clip: true

    // Clicks on the phone never reach the dim behind it.
    MouseArea {
        anchors.fill: parent
    }

    Image {
        anchors.fill: parent
        anchors.margins: root.border.width
        source: W.fileUrl(PhonePanel.wallpaper)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // The full picture isn't needed at phone size.
        sourceSize.height: 1200
        visible: status === Image.Ready

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.25)
        }
    }

    Item {
        id: keys
        anchors.fill: parent
        focus: true

        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Escape)
                return;
            if (event.modifiers & Qt.ShiftModifier)
                PhonePanel.hide();
            else
                PhonePanel.back();
            event.accepted = true;
        }

        // Back, put away, pin.
        Item {
            id: top
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 18
            height: 32
            z: 1

            TopButton {
                anchors.left: parent.left
                visible: PhonePanel.app !== "home"
                glyph: 0xF0141 // chevron-left
                tip: "Back"
                onClicked: PhonePanel.goTo("home")
            }

            Row {
                anchors.right: parent.right
                spacing: 6

                TopButton {
                    visible: root.docked
                    glyph: 0xF0142 // chevron-right
                    tip: "Put away (Shift+Esc)"
                    onClicked: {
                        if (!PhonePanel.focused)
                            PhonePanel.show(PhonePanel.app);
                        PhonePanel.hide();
                    }
                }
                TopButton {
                    glyph: root.docked ? 0xF0404 : 0xF0403 // pin-off : pin
                    tip: root.docked ? "Unpin" : "Pin to the side"
                    onClicked: root.docked ? PhonePanel.unpin() : PhonePanel.pin()
                }
            }
        }

        Loader {
            anchors.fill: parent
            active: root.live
            sourceComponent: {
                const a = root.apps.find(x => x.id === PhonePanel.app);
                return a && a.ready ? a.screen : home;
            }
        }
    }

    Component {
        id: home
        HomeScreen {
            apps: root.apps.filter(a => a.listed)
            topInset: top.y + top.height
        }
    }

    Component {
        id: musicApp
        MusicApp {}
    }
    Component {
        id: phoneApp
        KdeConnectApp {}
    }
}
