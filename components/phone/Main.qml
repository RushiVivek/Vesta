import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The phone, and commands for keybinds:
//   qs -c vesta ipc call phone toggle        (SUPER+A)
//   qs -c vesta ipc call phone open music    (straight into an app)
//   qs -c vesta ipc call phone pin           (SUPER+SHIFT+A: pin / unpin)
//   qs -c vesta ipc call phone timer 300     (a 5-minute timer)
//   qs -c vesta ipc call phone stopRinging   (silence alarms and timers)
Scope {
    PhoneCentre {}
    PhoneDock {}

    // Alarms ring with the phone closed, so their service starts with the
    // shell rather than when the Clock app first opens.
    Component.onCompleted: Alarms.loaded

    IpcHandler {
        target: "phone"

        function toggle(): void {
            PhonePanel.toggle();
        }
        function open(app: string): void {
            PhonePanel.show(app);
        }
        function close(): void {
            PhonePanel.close();
        }
        // Pins the phone to the side, or unpins it back into the middle.
        function pin(): void {
            PhonePanel.togglePin();
        }
        // Starts the Clock's countdown for this many seconds.
        function timer(seconds: int): void {
            Alarms.startTimer(seconds * 1000);
        }
        // Stops everything that's ringing (alarms and the timer).
        function stopRinging(): void {
            for (const r of Alarms.ringing)
                Alarms.stop(r.key);
        }
        // What the clock has going, for checking it from a terminal.
        function clock(): string {
            return JSON.stringify({ alarms: Alarms.alarms, ringing: Alarms.ringing, timer: Alarms.timerState,
                timerEnd: Alarms.timerEnd, pomodoro: Alarms.pomoPhase, seenAt: Alarms.seenAt });
        }
        // The phone's state, for checking what it thinks it's doing.
        function state(): string {
            return JSON.stringify({ centre: PhonePanel.centre, pinned: PhonePanel.pinned, hidden: PhonePanel.hidden,
                focused: PhonePanel.focused, waiting: PhonePanel.waiting, app: PhonePanel.app, monitor: PhonePanel.dockScreen });
        }
    }
}
