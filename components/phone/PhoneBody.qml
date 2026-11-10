import QtQuick
import QtQuick.Effects
import qs.core
import qs.services
import "../../services/lib/wallpaper.js" as W
import "music"
import "kdeconnect"
import "clock"
import "calendar"
import "weather"
import "notes"
import "gallery"
import "camera"
import "clipboard"
import "calculator"

// The phone itself: a dark bezel around a rounded screen, and on the screen
// the wallpaper, a status bar (time, network, battery), the home screen or
// the open app, and a navigation bar (back, home, pin, put away). Both
// windows (middle and docked) show one of these; what it shows lives in
// PhonePanel, so moving between them loses nothing.
//
// Docked, the bezel lights up in the accent colour while the phone has the
// keyboard, so you can see where your typing goes.
//
// Esc goes back to the home screen, then lets go (docked) or closes (in the
// middle). Shift+Esc puts the docked phone away until the next SUPER+A.
// While something rings, its popup shows over any app; Enter stops it.
Item {
    id: root

    property bool docked: false
    // Whether its window is on screen. Off screen, no app is built, so
    // nothing keeps looking lyrics up or asking the player where it is.
    property bool live: true
    // Docked and holding the keyboard: the bezel says so.
    readonly property bool keyed: docked && PhonePanel.focused

    readonly property int bezel: 10
    readonly property int screenRadius: 34

    // Each app's screen, by PhonePanel.app name. `ready`: it can open;
    // `listed`: the home screen shows it (Phone only with a paired phone in
    // reach, but once open it stays, saying "Not reachable" if it drops).
    readonly property var apps: [
        { id: "music", name: "Music", glyph: 0xF075A, tint: "#e05a7a", screen: musicApp, ready: true, listed: true },
        { id: "clock", name: "Clock", glyph: 0xF0150, tint: "#5b8def", screen: clockApp, ready: true, listed: true },
        { id: "calendar", name: "Calendar", glyph: 0xF00ED, tint: "#e8a33d", screen: calendarApp, ready: true, listed: true },
        { id: "weather", name: "Weather", glyph: 0xF0595, tint: "#3fa7d6", screen: weatherApp, ready: true, listed: true },
        { id: "notes", name: "Notes", glyph: 0xF11D7, tint: "#f2c94c", screen: notesApp, ready: true, listed: true },
        { id: "gallery", name: "Gallery", glyph: 0xF02F9, tint: "#c46bd6", screen: galleryApp, ready: true, listed: true },
        { id: "camera", name: "Camera", glyph: 0xF0100, tint: "#7a8899", screen: cameraApp, ready: true, listed: true },
        { id: "clipboard", name: "Clipboard", glyph: 0xF0147, tint: "#5bbf6a", screen: clipboardApp, ready: true, listed: true },
        { id: "calculator", name: "Calculator", glyph: 0xF00EC, tint: "#f08a4b", screen: calculatorApp, ready: true, listed: true },
        { id: "kdeconnect", name: "Phone", glyph: 0xF011C, tint: "#4fc09a", screen: phoneApp,
            ready: KdeConnect.installed, listed: KdeConnect.available }
    ]

    function takeFocus() {
        keys.forceActiveFocus();
    }

    // The bezel, with a soft shadow that turns into an accent glow while
    // the docked phone has the keyboard.
    ModeFrame {
        id: frame
        role: "device"
        active: root.keyed
        anchors.fill: parent
        radius: root.screenRadius + root.bezel
        color: "#0e0e12"
        borderWidth: root.keyed ? 2 : 1
        borderColor: root.keyed ? Theme.accent : Qt.rgba(1, 1, 1, 0.14)

        Behavior on borderColor {
            ColorAnimation {
                duration: 150
            }
        }

        // Clicks on the phone never reach the dim behind it.
        MouseArea {
            anchors.fill: parent
        }
    }
    MultiEffect {
        anchors.fill: frame
        source: frame
        z: -1
        shadowEnabled: true
        shadowColor: root.keyed ? Theme.accent : "black"
        shadowOpacity: root.keyed ? 0.9 : 0.5
        shadowBlur: 1.0
        blurMax: 24
    }

    // The screen: everything on it is cut to its rounded corners.
    Item {
        id: screen
        anchors.fill: parent
        anchors.margins: root.bezel
        // Clear of a mode's shadow on the case (its frame's inset).
        anchors.rightMargin: root.bezel + frame.inset
        anchors.bottomMargin: root.bezel + frame.inset
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: screenMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: Theme.base
        }

        Image {
            anchors.fill: parent
            source: W.fileUrl(PhonePanel.wallpaper)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            // The full picture isn't needed at phone size.
            sourceSize.height: 1200
            visible: status === Image.Ready

            // Darkened so the icons read (a setting, per mode).
            Rectangle {
                anchors.fill: parent
                visible: PhonePanel.dim
                color: Qt.rgba(0, 0, 0, 0.25)
            }
        }

        Item {
            id: keys
            anchors.fill: parent
            focus: true

            // Esc and Shift+Esc are the phone's; other keys go to the open
            // app, if it has any (Music's media keys).
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    if (event.modifiers & Qt.ShiftModifier)
                        PhonePanel.hide();
                    else
                        PhonePanel.back();
                    event.accepted = true;
                } else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && ringPopup.stopNewest()) {
                    event.accepted = true;
                } else if (appLoader.item?.handleKey) {
                    event.accepted = appLoader.item.handleKey(event);
                }
            }

            StatusBar {
                id: statusBar
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                z: 1
            }

            Loader {
                id: appLoader
                anchors.top: statusBar.bottom
                anchors.bottom: hints.top
                anchors.left: parent.left
                anchors.right: parent.right
                active: root.live
                sourceComponent: {
                    const a = root.apps.find(x => x.id === PhonePanel.app);
                    return a && a.ready ? a.screen : home;
                }
            }

            // The open app's keys (its `keyHints`), while they'd work: the
            // phone has the keyboard.
            // On the mode's tag (Normal: none, quiet text on the wallpaper).
            Item {
                id: hints
                anchors.bottom: nav.top
                anchors.left: parent.left
                anchors.right: parent.right
                readonly property string hintText: appLoader.item?.keyHints ?? ""
                visible: hintText !== "" && (PhonePanel.centre || PhonePanel.focused)
                height: visible ? 20 + 2 * hintBox.padding : 0

                ModeFrame {
                    id: hintBox
                    role: "tag"
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: hintLabel.width + 2 * padding
                    height: hintLabel.implicitHeight + 2 * padding
                    color: "transparent"
                    borderWidth: 0
                    mutedColor: Qt.rgba(1, 1, 1, 0.5)

                    Text {
                        id: hintLabel
                        x: hintBox.padding
                        y: hintBox.padding
                        width: Math.min(implicitWidth, hints.width - 2 * hintBox.padding)
                        text: hints.hintText
                        elide: Text.ElideRight
                        color: hintBox.muted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.body(11)
                        font.capitalization: hintBox.capitalization
                        font.weight: hintBox.strong ? Font.Bold : Font.Normal
                    }
                }
            }

            RingPopup {
                id: ringPopup
                anchors.top: statusBar.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 12
                z: 2
            }

            NavBar {
                id: nav
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                docked: root.docked
                z: 1
            }
        }
    }

    Rectangle {
        id: screenMask
        width: screen.width
        height: screen.height
        radius: root.screenRadius
        visible: false
        layer.enabled: true
    }

    Component {
        id: home
        HomeScreen {
            apps: root.apps.filter(a => a.listed)
        }
    }

    Component {
        id: musicApp
        MusicApp {}
    }
    Component {
        id: clockApp
        ClockApp {}
    }
    Component {
        id: calendarApp
        CalendarApp {}
    }
    Component {
        id: weatherApp
        WeatherApp {}
    }
    Component {
        id: notesApp
        NotesApp {}
    }
    Component {
        id: galleryApp
        GalleryApp {}
    }
    Component {
        id: cameraApp
        CameraApp {}
    }
    Component {
        id: clipboardApp
        ClipboardApp {}
    }
    Component {
        id: calculatorApp
        CalculatorApp {}
    }
    Component {
        id: phoneApp
        KdeConnectApp {}
    }
}
