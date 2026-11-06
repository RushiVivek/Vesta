import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// The phone, and commands for keybinds:
//   qs -c vesta ipc call phone toggle        (SUPER+A)
//   qs -c vesta ipc call phone open music    (straight into an app)
//   qs -c vesta ipc call phone open clipboard  (SUPER+V)
//   qs -c vesta ipc call phone pin           (SUPER+SHIFT+A: pin / unpin)
//   qs -c vesta ipc call phone timer 300     (a 5-minute timer)
//   qs -c vesta ipc call phone stopRinging   (silence alarms and timers)
//   qs -c vesta ipc call phone screenshot region   (screen, region or window)
//   qs -c vesta ipc call phone record        (start / stop recording the screen)
Scope {
    PhoneCentre {}
    PhoneDock {}

    // Alarms ring, calendar reminders show and the clipboard history fills
    // with the phone closed, so their services start with the shell rather
    // than with their apps.
    Component.onCompleted: {
        Alarms.loaded;
        Calendar.dir;
        Clipboard.wanted;
    }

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
        // A screenshot: "screen", "region" or "window".
        function screenshot(mode: string): void {
            Screenshots.take(mode);
        }
        // Starts recording the focused monitor, or stops the recording.
        function record(): void {
            Recorder.toggle();
        }
        // What the clock has going, for checking it from a terminal.
        function clock(): string {
            return JSON.stringify({ alarms: Alarms.alarms, ringing: Alarms.ringing, timer: Alarms.timerState,
                timerEnd: Alarms.timerEnd, pomodoro: Alarms.pomoPhase, seenAt: Alarms.seenAt, ticking: Alarms.ticking });
        }
        // The calendar's events, for checking it from a terminal.
        function calendar(): string {
            return JSON.stringify(Calendar.events.map(e => ({ summary: e.summary, start: e.start, end: e.end, allDay: e.allDay, reminder: e.reminder, path: e.path })));
        }
        // The phone's state, for checking what it thinks it's doing.
        function state(): string {
            return JSON.stringify({ centre: PhonePanel.centre, pinned: PhonePanel.pinned, hidden: PhonePanel.hidden,
                focused: PhonePanel.focused, waiting: PhonePanel.waiting, app: PhonePanel.app, monitor: PhonePanel.dockScreen });
        }
    }
}
