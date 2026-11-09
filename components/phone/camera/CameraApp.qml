import QtQuick
import qs.core
import qs.services
import "../common"
import "../../../services/lib/capture.js" as Ca

// The Camera: screenshots (the whole screen, a region you draw, or a window
// you pick) and screen recordings (the screen or a region, with the
// desktop's sound and/or the microphone). Shots land in the Gallery and on
// the clipboard. While recording, the bar shows a red timer too.
Item {
    id: root

    readonly property var tabs: [{ id: "shot", name: "Screenshot" }, { id: "record", name: "Record" }]
    property string target: "screen"

    readonly property string keyHints: PhonePanel.cameraTab === "shot" ? "S screen · R region · W window · Tab record"
        : "Space start/stop · M mic · D desktop audio · Tab screenshot"

    function handleKey(event: var): bool {
        if (event.key === Qt.Key_Tab) {
            PhonePanel.cameraTab = PhonePanel.cameraTab === "shot" ? "record" : "shot";
            return true;
        }
        if (PhonePanel.cameraTab === "shot") {
            const mode = ({ [Qt.Key_S]: "screen", [Qt.Key_R]: "region", [Qt.Key_W]: "window" })[event.key];
            if (mode) {
                Screenshots.take(mode);
                return true;
            }
            return false;
        }
        if (event.key === Qt.Key_Space) {
            Recorder.recording ? Recorder.stop() : Recorder.start(target);
            return true;
        }
        if (event.key === Qt.Key_M) {
            Settings.recordMic = !Settings.recordMic;
            return true;
        }
        if (event.key === Qt.Key_D) {
            Settings.recordDesktop = !Settings.recordDesktop;
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Tabs {
        id: tabRow
        anchors.top: parent.top
        anchors.topMargin: 12
        anchors.horizontalCenter: parent.horizontalCenter
        model: root.tabs
        current: PhonePanel.cameraTab
        onPicked: id => PhonePanel.cameraTab = id
    }

    // Screenshot: three big tiles.
    Column {
        anchors.top: tabRow.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        anchors.topMargin: 24
        spacing: 12
        visible: PhonePanel.cameraTab === "shot"

        Repeater {
            model: [
                { mode: "screen", name: "Screen", glyph: 0xF0379, hint: "The whole monitor" },
                { mode: "region", name: "Region", glyph: 0xF0489, hint: "Draw a box" },
                { mode: "window", name: "Window", glyph: 0xF05AF, hint: "Click a window" }
            ]

            Rectangle {
                required property var modelData
                width: parent.width
                height: 76
                radius: 18
                opacity: Screenshots.busy ? 0.5 : 1
                color: tap.containsMouse ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(1, 1, 1, 0.1)

                Row {
                    anchors.left: parent.left
                    anchors.leftMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 16

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: String.fromCodePoint(modelData.glyph)
                        color: Theme.accent
                        font.family: Theme.iconFont
                        font.pixelSize: 30
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        Text {
                            text: modelData.name
                            color: "white"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(16)
                            font.weight: Font.DemiBold
                        }
                        Text {
                            text: modelData.hint
                            color: Qt.rgba(1, 1, 1, 0.6)
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.body(12)
                        }
                    }
                }
                MouseArea {
                    id: tap
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Screenshots.take(modelData.mode)
                }
            }
        }
    }

    // Record: what, which sound, start / stop.
    Column {
        anchors.top: tabRow.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16
        anchors.topMargin: 24
        spacing: 16
        visible: PhonePanel.cameraTab === "record"

        Chips {
            visible: !Recorder.recording
            model: [{ id: "screen", name: "Screen" }, { id: "region", name: "Region" }]
            current: root.target
            onPicked: id => root.target = id
        }

        Repeater {
            model: [{ name: "Microphone", key: "recordMic" }, { name: "Desktop audio", key: "recordDesktop" }]

            Item {
                required property var modelData
                width: parent.width
                height: 36
                visible: !Recorder.recording

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.name
                    color: "white"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.body(15)
                }
                Switch {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    checked: Settings[modelData.key]
                    onToggled: on => Settings[modelData.key] = on
                }
            }
        }

        Text {
            width: parent.width
            visible: Recorder.recording
            horizontalAlignment: Text.AlignHCenter
            text: Ca.elapsed(clock.now - Recorder.startedAt)
            color: "white"
            font.family: Theme.titleFont
            font.pixelSize: Theme.title(56)
            font.weight: Theme.titleWeight

            QtObject {
                id: clock
                property real now: Date.now()
            }
            Timer {
                running: Recorder.recording
                interval: 500
                repeat: true
                triggeredOnStart: true
                onTriggered: clock.now = Date.now()
            }
        }

        PillButton {
            anchors.horizontalCenter: parent.horizontalCenter
            primary: !Recorder.recording
            danger: Recorder.recording
            enabled: !Recorder.starting
            glyph: Recorder.recording ? 0xF04DB : 0xF044A // stop / record
            text: Recorder.recording ? "Stop" : "Start recording"
            onClicked: Recorder.recording ? Recorder.stop() : Recorder.start(root.target)
        }
    }
}
