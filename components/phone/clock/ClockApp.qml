import QtQuick
import qs.core
import qs.services
import "../common"

// The Clock app: tabs for Alarms, Timer, Stopwatch and Pomodoro, and, while
// anything rings, a banner on top to stop or snooze it. The clocks run in
// the Alarms service, so they keep going with the app (or phone) closed.
//
// Keys: Tab switches tabs; Space starts / pauses the timer, stopwatch or
// pomodoro; L takes a lap.
Item {
    id: root

    readonly property var tabs: [{ id: "alarms", name: "Alarms" }, { id: "timer", name: "Timer" }, { id: "stopwatch", name: "Stopwatch" }, { id: "pomodoro", name: "Pomodoro" }]
    readonly property bool editing: PhonePanel.sub.startsWith("alarm:")

    Component.onCompleted: Alarms.ticking = true
    Component.onDestruction: Alarms.ticking = false

    function handleKey(event: var): bool {
        if (editing)
            return false;
        const tab = PhonePanel.clockTab;
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const i = tabs.findIndex(t => t.id === tab);
            const d = event.key === Qt.Key_Backtab ? tabs.length - 1 : 1;
            PhonePanel.clockTab = tabs[(i + d) % tabs.length].id;
            return true;
        }
        if (event.key === Qt.Key_Space) {
            if (tab === "timer")
                Alarms.timerState === "running" ? Alarms.pauseTimer() : Alarms.resumeTimer();
            else if (tab === "stopwatch")
                Alarms.swStart > 0 ? Alarms.pauseStopwatch() : Alarms.startStopwatch();
            else if (tab === "pomodoro")
                Alarms.pomoPhase === "" ? Alarms.startPomodoro() : Alarms.skipPomodoro();
            else
                return false;
            return true;
        }
        if (event.key === Qt.Key_L && tab === "stopwatch") {
            Alarms.lap();
            return true;
        }
        return false;
    }

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.45)
    }

    Column {
        id: banner
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 8
        z: 1

        Repeater {
            model: Alarms.ringing

            Rectangle {
                required property var modelData
                width: banner.width
                height: 64
                radius: 18
                color: Theme.accent

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.right: buttons.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: parent.modelData.label
                    textFormat: Text.PlainText
                    elide: Text.ElideRight
                    color: Theme.onAccent
                    font.family: Theme.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                }
                Row {
                    id: buttons
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6

                    PillButton {
                        visible: modelData.snoozable
                        text: "Snooze"
                        onClicked: Alarms.snooze(modelData.key)
                    }
                    PillButton {
                        text: "Stop"
                        onClicked: Alarms.stop(modelData.key)
                    }
                }
            }
        }
    }

    Tabs {
        id: tabRow
        anchors.top: banner.bottom
        anchors.topMargin: Alarms.ringing.length > 0 ? 12 : 0
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !root.editing
        model: root.tabs
        current: PhonePanel.clockTab
        onPicked: id => PhonePanel.clockTab = id
    }

    Item {
        anchors.top: root.editing ? banner.bottom : tabRow.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16

        AlarmsPage {
            anchors.fill: parent
            visible: !root.editing && PhonePanel.clockTab === "alarms"
        }
        TimerPage {
            anchors.fill: parent
            visible: !root.editing && PhonePanel.clockTab === "timer"
        }
        StopwatchPage {
            anchors.fill: parent
            visible: !root.editing && PhonePanel.clockTab === "stopwatch"
        }
        PomodoroPage {
            anchors.fill: parent
            visible: !root.editing && PhonePanel.clockTab === "pomodoro"
        }
        Loader {
            anchors.fill: parent
            active: root.editing
            sourceComponent: AlarmForm {
                alarmId: PhonePanel.sub.slice("alarm:".length)
            }
        }
    }
}
