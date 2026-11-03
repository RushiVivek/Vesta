import QtQuick
import QtTest
import "../services/lib/clock.js" as C

TestCase {
    name: "Clock"

    // 3 Nov 2026 is a Tuesday.
    function at(h, m, d) {
        return new Date(2026, 10, d ?? 3, h, m).getTime();
    }
    function alarm(o) {
        return Object.assign({ id: "a", hour: 7, minute: 30, days: [], on: true, label: "", snoozeUntil: 0, snoozes: 0, snoozeMin: 5, snoozeLimit: -1 }, o);
    }

    function test_nextFire() {
        compare(C.nextFire(alarm({}), at(6, 0)), at(7, 30));
        compare(C.nextFire(alarm({}), at(7, 30)), at(7, 30, 4));
        compare(C.nextFire(alarm({ days: [6] }), at(8, 0)), at(7, 30, 7));
        compare(C.nextFire(alarm({ days: [2] }), at(7, 0)), at(7, 30));
        compare(C.nextFire(alarm({ on: false }), at(6, 0)), -1);
        compare(C.nextFire(alarm({ snoozeUntil: at(6, 5) }), at(6, 0)), at(6, 5));
        compare(C.nextFire(alarm({ snoozeUntil: at(6, 5) }), at(6, 10)), at(7, 30));
    }

    function test_check() {
        const a = alarm({});
        compare(C.check(a, at(7, 29), at(7, 30) + 400), { at: at(7, 30), missed: false });
        compare(C.check(a, at(7, 30) + 400, at(7, 30) + 1400), null);   // not twice
        compare(C.check(a, at(1, 0), at(9, 0)), { at: at(7, 30), missed: true });   // slept through it
        compare(C.check(a, at(7, 29), at(7, 30) + 59000).missed, false);
        compare(C.check(a, 0, at(9, 0)), null);
        compare(C.check(alarm({ on: false }), at(7, 29), at(7, 31)), null);
        compare(C.afterRing(a).on, false);
        compare(C.afterRing(alarm({ days: [1], snoozes: 2, snoozeUntil: 5 })).snoozes, 0);
        compare(C.afterRing(alarm({ days: [1], snoozeUntil: 5 })).snoozeUntil, 0);
        compare(C.afterRing(alarm({ days: [1] })).on, true);
    }

    function test_snooze() {
        const a = alarm({ days: [1], snoozes: 2 });
        const s = C.snoozed(a, at(7, 31));
        compare(s.snoozeUntil, at(7, 36));
        compare(s.snoozes, 3);
        compare(C.canSnooze(a, 3), true);
        compare(C.canSnooze(s, 3), false);
        compare(C.canSnooze(s, 0), true);   // 0 = forever
        compare(C.canSnooze(a, -1), false);  // -1 = off
        compare(C.snoozed(alarm({ snoozeMin: 10 }), at(7, 31)).snoozeUntil, at(7, 41));
    }

    function test_limitFor() {
        compare(C.limitFor(alarm({}), 3), 3);                     // default: the setting
        compare(C.limitFor(alarm({ snoozeLimit: 5 }), 3), 5);
        compare(C.limitFor(alarm({ snoozeLimit: 0 }), 3), 0);     // forever
        compare(C.limitFor(alarm({ snoozeLimit: -2 }), 3), -1);   // off
    }

    function test_parseAlarms() {
        compare(C.parseAlarms("junk"), { alarms: [], pomodoro: { work: 25, short: 5, long: 15, every: 4 }, seenAt: 0 });
        const r = C.parseAlarms(JSON.stringify({ alarms: [{ id: "x", hour: 25, minute: 0 }, { id: "y", hour: 6, minute: 5 }, "nope"], seenAt: 42, pomodoro: { work: 50 } }));
        compare(r.alarms.length, 1);
        compare(r.alarms[0], { id: "y", hour: 6, minute: 5, days: [], on: true, label: "", snoozeUntil: 0, snoozes: 0, snoozeMin: 5, snoozeLimit: -1 });
        const t = C.parseAlarms(JSON.stringify({ alarms: [{ id: "t", hour: 1, minute: 2, snoozeMin: 10, snoozeLimit: -2 }, { id: "u", hour: 1, minute: 2, snoozeMin: 0, snoozeLimit: 500 }] })).alarms;
        compare([t[0].snoozeMin, t[0].snoozeLimit], [10, -2]);
        compare([t[1].snoozeMin, t[1].snoozeLimit], [5, -1]);
        compare(r.seenAt, 42);
        compare(r.pomodoro, { work: 50, short: 5, long: 15, every: 4 });
        compare(C.parseAlarms(JSON.stringify({ alarms: [{ id: "z", hour: 1, minute: 2, days: [1, 9, "x", 3] }] })).alarms[0].days, [1, 3]);
    }

    function test_labels() {
        compare(C.daysLabel([]), "Once");
        compare(C.daysLabel([0, 1, 2, 3, 4, 5, 6]), "Every day");
        compare(C.daysLabel([1, 2, 3, 4, 5]), "Weekdays");
        compare(C.daysLabel([6, 0]), "Weekends");
        compare(C.daysLabel([3, 1]), "Mon, Wed");
        compare(C.daysLabel([0, 1]), "Mon, Sun");
        compare(C.stopwatch(61234), "1:01.23");
        compare(C.stopwatch(0), "0:00.00");
        compare(C.stopwatch(3600000), "1:00:00.00");
    }

    function test_pomodoro() {
        const p = C.DEFAULT_POMODORO;
        compare(C.pomodoroNext("work", 0, p), { phase: "short", done: 1, minutes: 5 });
        compare(C.pomodoroNext("work", 3, p), { phase: "long", done: 4, minutes: 15 });
        compare(C.pomodoroNext("short", 1, p), { phase: "work", done: 1, minutes: 25 });
        compare(C.pomodoroNext("long", 4, p), { phase: "work", done: 4, minutes: 25 });
    }

    function test_parseRing() {
        compare(C.parseRing("42\nsnooze\n"), { id: 42, action: "snooze" });
        compare(C.parseRing("42\nstop\n"), { id: 42, action: "stop" });
        compare(C.parseRing("42\n"), { id: 42, action: "stop" });
        compare(C.parseRing(""), { id: -1, action: "stop" });
    }

    function test_parseClock() {
        compare(C.parseClock("9:30"), 570);
        compare(C.parseClock("09:30"), 570);
        compare(C.parseClock("21:05"), 1265);
        compare(C.parseClock("9"), 540);
        compare(C.parseClock("0930"), 570);
        compare(C.parseClock("9:30 pm"), 1290);
        compare(C.parseClock("12:15 AM"), 15);
        compare(C.parseClock("12 pm"), 720);
        compare(C.parseClock(" 7.45 "), 465);
        compare(C.parseClock("24:00"), -1);
        compare(C.parseClock("9:60"), -1);
        compare(C.parseClock("13 pm"), -1);
        compare(C.parseClock("soon"), -1);
        compare(C.parseClock(""), -1);
    }
}
