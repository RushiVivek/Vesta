import QtQuick
import QtTest
import "../services/lib/ics.js" as I

TestCase {
    name: "Ics"

    readonly property string crlf: "\r\n"

    function cal(lines) {
        return ["BEGIN:VCALENDAR", "VERSION:2.0", "BEGIN:VEVENT"].concat(lines, ["END:VEVENT", "END:VCALENDAR"]).join(crlf);
    }

    function test_parseBasic() {
        const e = I.parse(cal(["UID:a@x", "SUMMARY:Dentist", "DTSTART:20261103T090000", "DTEND:20261103T100000",
            "BEGIN:VALARM", "ACTION:DISPLAY", "TRIGGER:-PT15M", "END:VALARM"]));
        compare(e.uid, "a@x");
        compare(e.summary, "Dentist");
        compare(e.start.getTime(), new Date(2026, 10, 3, 9, 0).getTime());
        compare(e.end.getTime(), new Date(2026, 10, 3, 10, 0).getTime());
        compare(e.allDay, false);
        compare(e.reminder, 15);
        compare(e.recurring, false);
    }

    function test_parseOdd() {
        const e = I.parse(cal(["UID:b", "SUMMARY:Long title that is fold", " ed\\, with\; escapes\\nnext", "DTSTART:20261103T033000Z", "DURATION:PT1H30M", "RRULE:FREQ=WEEKLY"]));
        compare(e.summary, "Long title that is folded, with; escapes\nnext");
        compare(e.start.getTime(), Date.UTC(2026, 10, 3, 3, 30));
        compare(e.end.getTime() - e.start.getTime(), 90 * 60000);
        compare(e.recurring, true);
        compare(e.reminder, -1);
        const t = I.parse(cal(["UID:c", "DTSTART;TZID=Asia/Kolkata:20261104T180000"]));
        compare(t.start.getTime(), new Date(2026, 10, 4, 18, 0).getTime());
        compare(t.end.getTime(), t.start.getTime());
        compare(t.summary, "");
        const d = I.parse(cal(["UID:d", "DTSTART;VALUE=DATE:20261103", "DTEND;VALUE=DATE:20261106"]));
        compare(d.allDay, true);
        compare(I.onDay([d], new Date(2026, 10, 5)).length, 1);
        compare(I.onDay([d], new Date(2026, 10, 6)).length, 0);
        const one = I.parse(cal(["UID:e", "DTSTART;VALUE=DATE:20261103"]));
        compare(one.end.getTime(), new Date(2026, 10, 4).getTime());
        compare(I.parse(cal(["UID:f", "DTSTART:20261103T090000", "BEGIN:VALARM", "TRIGGER:-P1D", "END:VALARM"])).reminder, 1440);
        compare(I.parse(cal(["UID:g", "DTSTART:20261103T090000", "BEGIN:VALARM", "TRIGGER:PT0S", "END:VALARM"])).reminder, 0);
        compare(I.parse(cal(["UID:h", "DTSTART:20261103T090000", "BEGIN:VALARM", "TRIGGER;VALUE=DATE-TIME:20261103T080000Z", "END:VALARM"])).reminder, -1);
        compare(I.parse("BEGIN:VCALENDAR\r\nEND:VCALENDAR"), null);
        compare(I.parse(cal(["UID:x", "SUMMARY:no start"])), null);
        compare(I.parse("junk"), null);
        // LF-only files and lowercase escapes read the same.
        compare(I.parse("BEGIN:VEVENT\nUID:i\nSUMMARY:a\\Nb\\\\c\nDTSTART:20261103T090000\nEND:VEVENT").summary, "a\nb\\c");
    }

    function test_roundTrip() {
        const ev = { uid: "u@vesta", summary: "A, b; c", start: new Date(2026, 10, 3), end: new Date(2026, 10, 4), allDay: true, reminder: 1440, recurring: false, path: "" };
        const text = I.serialize(ev, Date.UTC(2026, 10, 1));
        verify(text.indexOf("DTSTART;VALUE=DATE:20261103\r\n") !== -1);
        verify(text.indexOf("DTEND;VALUE=DATE:20261104\r\n") !== -1);
        verify(text.indexOf("DTSTAMP:20261101T000000Z\r\n") !== -1);
        verify(text.endsWith("END:VCALENDAR\r\n"));
        const back = I.parse(text);
        compare(back.summary, "A, b; c");
        compare(back.reminder, 1440);
        compare(back.allDay, true);
        const timed = { uid: "t@vesta", summary: "x".repeat(200) + " ünïcødé", start: new Date(2026, 10, 3, 9, 5), end: new Date(2026, 10, 3, 9, 35), allDay: false, reminder: -1, recurring: false, path: "" };
        const t2 = I.serialize(timed, 0);
        verify(t2.indexOf("DTSTART:20261103T090500\r\n") !== -1);
        verify(t2.indexOf("BEGIN:VALARM") === -1);
        // Folded at 75 octets (UTF-8), never inside a character.
        verify(t2.split("\r\n").every(l => unescape(encodeURIComponent(l)).length <= 75));
        compare(I.parse(t2).summary, timed.summary);
    }

    function test_updateKeeps() {
        const raw = cal(["UID:z", "SUMMARY:Old", "DTSTART:20261103T090000", "DURATION:PT1H", "ATTENDEE:mailto:x@y", "RRULE:FREQ=DAILY", "X-FOO:bar",
            "BEGIN:VALARM", "TRIGGER:-PT5M", "END:VALARM"]);
        const ev = I.parse(raw);
        ev.summary = "New";
        ev.reminder = -1;
        const out = I.update(raw, ev, 0);
        for (const keep of ["ATTENDEE:mailto:x@y", "RRULE:FREQ=DAILY", "X-FOO:bar", "UID:z", "BEGIN:VCALENDAR", "END:VCALENDAR"])
            verify(out.indexOf(keep) !== -1, keep);
        verify(out.indexOf("DURATION") === -1);
        verify(out.indexOf("VALARM") === -1);
        const back = I.parse(out);
        compare(back.summary, "New");
        compare(back.end.getTime() - back.start.getTime(), 3600000);
        compare(back.reminder, -1);
    }

    function test_grid() {
        const g = I.monthGrid(2026, 10, 1);   // November 2026, Monday first
        compare(g.length, 42);
        compare(g[0].getTime(), new Date(2026, 9, 26).getTime());
        compare(I.monthGrid(2026, 10, 0)[0].getTime(), new Date(2026, 10, 1).getTime());   // 1 Nov is a Sunday
        compare(I.reminderAt({ start: new Date(2026, 10, 3, 9, 0), reminder: 15 }), new Date(2026, 10, 3, 8, 45).getTime());
        compare(I.reminderAt({ start: new Date(), reminder: -1 }), -1);
    }

    function test_onDayOrder() {
        const a = { summary: "late", start: new Date(2026, 10, 3, 18), end: new Date(2026, 10, 3, 19), allDay: false };
        const b = { summary: "allday", start: new Date(2026, 10, 3), end: new Date(2026, 10, 4), allDay: true };
        const c = { summary: "early", start: new Date(2026, 10, 3, 8), end: new Date(2026, 10, 3, 9), allDay: false };
        const over = { summary: "overnight", start: new Date(2026, 10, 2, 23), end: new Date(2026, 10, 3, 1), allDay: false };
        compare(I.onDay([a, b, c, over], new Date(2026, 10, 3)).map(e => e.summary), ["allday", "overnight", "early", "late"]);
        // A zero-length event still shows on its day.
        const z = { summary: "z", start: new Date(2026, 10, 3, 9), end: new Date(2026, 10, 3, 9), allDay: false };
        compare(I.onDay([z], new Date(2026, 10, 3)).length, 1);
    }

    function test_splitListing() {
        compare(I.splitListing("/a.ics\0X\0/b.ics\0Y\0"), [{ path: "/a.ics", text: "X" }, { path: "/b.ics", text: "Y" }]);
        compare(I.splitListing(""), []);
        verify(/^[0-9a-f]{16}@vesta$/.test(I.newUid()));
    }

    function test_isEventPath() {
        const dir = "/home/u/.local/share/vesta/calendar";
        verify(I.isEventPath(dir + "/abc@vesta.ics", dir));
        verify(!I.isEventPath(dir + "/sub/abc.ics", dir));
        verify(!I.isEventPath(dir + "/../../.bashrc", dir));
        verify(!I.isEventPath(dir + "/..ics/../x.ics", dir));
        verify(!I.isEventPath("/etc/passwd", dir));
        verify(!I.isEventPath(dir + "/notes.txt", dir));
        verify(!I.isEventPath(dir + "/.ics", dir));
        verify(!I.isEventPath(dir + "/a\nb.ics", dir));
        verify(!I.isEventPath(dir + "x/a.ics", dir));
    }

    function test_nextCheck() {
        // Never more than a minute away, so a suspend can't make a
        // reminder late (QML timers stop while the machine sleeps).
        compare(I.nextCheck([], 0, 1000), 60000);
        compare(I.nextCheck([1000 + 3600000], 1000, 1000), 60000);
        compare(I.nextCheck([1000 + 5000], 1000, 1000), 5050);
        compare(I.nextCheck([500], 1000, 1000), 60000);     // already past lastCheck
        compare(I.nextCheck([1010], 1000, 1000), 200);      // at least 200 ms
    }

    function test_endAt() {
        const start = new Date(2026, 10, 3, 22, 0);
        // An end time before the start means the next day.
        compare(I.endAt(start, 60).getTime(), new Date(2026, 10, 4, 1, 0).getTime());
        compare(I.endAt(start, 23 * 60 + 30).getTime(), new Date(2026, 10, 3, 23, 30).getTime());
        compare(I.endAt(start, 22 * 60).getTime(), start.getTime());
    }
}
