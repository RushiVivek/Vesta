import QtQuick
import qs.core
import qs.services
import "../common"

// The Clock app: tabs for Alarms, Timer, Stopwatch and Pomodoro (what's
// ringing shows over any app: RingPopup in PhoneBody). The clocks run in
// the Alarms service, so they keep going with the app (or phone) closed.
//
// Keys (shown under the app): Tab or 1–4 switch tabs; on Alarms N adds one,
// ↑↓ pick, Enter edits, Space turns it on / off, Delete (twice) removes it;
// elsewhere Space starts / pauses, R resets, L takes a lap. Ctrl+S saves the
// alarm form.
Item {
    id: root

    readonly property var tabs: [{ id: "alarms", name: "Alarms" }, { id: "timer", name: "Timer" }, { id: "stopwatch", name: "Stopwatch" }, { id: "pomodoro", name: "Pomodoro" }]
    readonly property bool editing: PhonePanel.sub.startsWith("alarm:")

    Component.onCompleted: Alarms.tickers++
    Component.onDestruction: Alarms.tickers--

    readonly property string keyHints: {
        if (editing)
            return "Ctrl+S save · Esc cancel";
        switch (PhonePanel.clockTab) {
        case "alarms": return "N new · ↑↓ pick · Enter edit · Space on/off · Del delete · Tab tabs";
        case "timer": return "Space start / pause · R reset · Tab tabs";
        case "stopwatch": return "Space start / pause · L lap · R reset · Tab tabs";
        default: return "Space start / skip · R stop · Tab tabs";
        }
    }

    function handleKey(event: var): bool {
        const ctrl = event.modifiers & Qt.ControlModifier;
        if (editing) {
            if (ctrl && event.key === Qt.Key_S) {
                form.item?.save();
                return true;
            }
            return false;
        }
        const tab = PhonePanel.clockTab;
        if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
            const i = tabs.findIndex(t => t.id === tab);
            const d = event.key === Qt.Key_Backtab ? tabs.length - 1 : 1;
            PhonePanel.clockTab = tabs[(i + d) % tabs.length].id;
            return true;
        }
        if (event.key >= Qt.Key_1 && event.key <= Qt.Key_4) {
            PhonePanel.clockTab = tabs[event.key - Qt.Key_1].id;
            return true;
        }
        if (tab === "alarms")
            return alarmsPage.handleKey(event);
        if (event.key === Qt.Key_Space) {
            if (tab === "timer") {
                if (Alarms.timerState === "running")
                    Alarms.pauseTimer();
                else if (Alarms.timerState === "paused")
                    Alarms.resumeTimer();
                else
                    timerPage.focusMinutes();
            } else if (tab === "stopwatch") {
                Alarms.swStart > 0 ? Alarms.pauseStopwatch() : Alarms.startStopwatch();
            } else {
                Alarms.pomoPhase === "" ? Alarms.startPomodoro() : Alarms.skipPomodoro();
            }
            return true;
        }
        if (event.key === Qt.Key_R) {
            if (tab === "timer")
                Alarms.resetTimer();
            else if (tab === "stopwatch")
                Alarms.resetStopwatch();
            else
                Alarms.stopPomodoro();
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

    Tabs {
        id: tabRow
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        visible: !root.editing
        model: root.tabs
        current: PhonePanel.clockTab
        onPicked: id => PhonePanel.clockTab = id
    }

    Item {
        anchors.top: root.editing ? parent.top : tabRow.bottom
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 16

        AlarmsPage {
            id: alarmsPage
            anchors.fill: parent
            visible: !root.editing && PhonePanel.clockTab === "alarms"
        }
        TimerPage {
            id: timerPage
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
            id: form
            anchors.fill: parent
            active: root.editing
            sourceComponent: AlarmForm {
                alarmId: PhonePanel.sub.slice("alarm:".length)
            }
        }
    }
}
