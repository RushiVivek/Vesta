.pragma library

// Calendar events as iCalendar (.ics) files, one event per file (the "vdir"
// layout CalDAV sync tools such as vdirsyncer use). Reads what other tools
// write (folded lines, escapes, UTC or zoned times, DURATION) and writes
// plain files; editing a file only replaces the lines Vesta owns.
//
// An Event is { uid, summary, start: Date, end: Date, allDay, reminder,
// recurring, path }: reminder is minutes before the start (-1 = none), end
// is exclusive (an all-day event on the 3rd ends on the 4th). Times with a
// TZID are read as local time: QML has no timezone database.

// Lines Vesta writes for an event; editing replaces these and keeps the rest.
var OWNED = ["SUMMARY", "DTSTART", "DTEND", "DURATION", "DTSTAMP"];

// Folded lines joined back up, either line ending.
function unfold(text) {
    return String(text).replace(/\r\n/g, "\n").replace(/\r/g, "\n").replace(/\n[ \t]/g, "").split("\n");
}

// "DTSTART;TZID=X:2026…" → { name: "DTSTART", params: "TZID=X", value }.
function contentLine(line) {
    let quoted = false, colon = -1;
    for (let i = 0; i < line.length && colon < 0; i++) {
        if (line[i] === '"')
            quoted = !quoted;
        else if (line[i] === ":" && !quoted)
            colon = i;
    }
    if (colon < 0)
        return null;
    const head = line.slice(0, colon);
    const semi = head.indexOf(";");
    return {
        name: (semi < 0 ? head : head.slice(0, semi)).toUpperCase(),
        params: semi < 0 ? "" : head.slice(semi + 1).toUpperCase(),
        value: line.slice(colon + 1)
    };
}

function unescapeText(s) {
    return s.replace(/\\([\\;,nN])/g, (m, c) => c === "n" || c === "N" ? "\n" : c);
}

function escapeText(s) {
    return s.replace(/\\/g, "\\\\").replace(/;/g, "\\;").replace(/,/g, "\\,").replace(/\r?\n/g, "\\n");
}

// A DATE or DATE-TIME value: { date, allDay }, or null.
function parseTime(value) {
    const m = /^(\d{4})(\d{2})(\d{2})(?:T(\d{2})(\d{2})(\d{2})(Z)?)?$/.exec(value.trim());
    if (!m)
        return null;
    const y = +m[1], mo = +m[2] - 1, d = +m[3];
    if (m[4] === undefined)
        return { date: new Date(y, mo, d), allDay: true };
    const h = +m[4], mi = +m[5], s = +m[6];
    return { date: m[7] ? new Date(Date.UTC(y, mo, d, h, mi, s)) : new Date(y, mo, d, h, mi, s), allDay: false };
}

// "-PT1H30M" → milliseconds (signed), or null.
function parseDuration(value) {
    const m = /^([+-])?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$/.exec(value.trim());
    if (!m || value.trim().replace(/[+-]/, "") === "P")
        return null;
    const ms = ((+(m[2] || 0) * 7 + +(m[3] || 0)) * 86400 + +(m[4] || 0) * 3600 + +(m[5] || 0) * 60 + +(m[6] || 0)) * 1000;
    return m[1] === "-" ? -ms : ms;
}

// The first VEVENT as an Event (path ""), or null.
function parse(text) {
    const lines = unfold(text);
    const start = lines.findIndex(l => l.trim().toUpperCase() === "BEGIN:VEVENT");
    if (start < 0)
        return null;
    const props = {};
    let trigger = null, depth = 0;
    for (let i = start + 1; i < lines.length; i++) {
        const p = contentLine(lines[i]);
        if (!p)
            continue;
        if (p.name === "BEGIN") {
            depth++;
            continue;
        }
        if (p.name === "END") {
            if (depth === 0)
                break;
            depth--;
            continue;
        }
        if (depth === 0) {
            if (!(p.name in props))
                props[p.name] = p;
        } else if (p.name === "TRIGGER" && trigger === null) {
            trigger = p;
        }
    }
    const st = props.DTSTART ? parseTime(props.DTSTART.value) : null;
    if (!st)
        return null;
    const allDay = st.allDay || props.DTSTART.params.indexOf("VALUE=DATE") !== -1 && props.DTSTART.params.indexOf("VALUE=DATE-TIME") === -1;
    let end = props.DTEND ? parseTime(props.DTEND.value)?.date ?? null : null;
    if (end === null && props.DURATION) {
        const d = parseDuration(props.DURATION.value);
        if (d !== null)
            end = new Date(st.date.getTime() + d);
    }
    if (end === null)
        end = allDay ? new Date(st.date.getFullYear(), st.date.getMonth(), st.date.getDate() + 1) : new Date(st.date.getTime());
    let reminder = -1;
    if (trigger !== null && trigger.params.indexOf("VALUE=DATE-TIME") === -1) {
        const d = parseDuration(trigger.value);
        if (d !== null && d <= 0)
            reminder = Math.round(-d / 60000);
    }
    return {
        uid: props.UID ? props.UID.value.trim() : "",
        summary: props.SUMMARY ? unescapeText(props.SUMMARY.value) : "",
        start: st.date,
        end: end,
        allDay: allDay,
        reminder: reminder,
        recurring: "RRULE" in props,
        path: ""
    };
}

function pad(n, w) {
    return String(n).padStart(w ?? 2, "0");
}

function dateValue(d) {
    return pad(d.getFullYear(), 4) + pad(d.getMonth() + 1) + pad(d.getDate());
}

function localValue(d) {
    return dateValue(d) + "T" + pad(d.getHours()) + pad(d.getMinutes()) + pad(d.getSeconds());
}

function utcValue(ms) {
    const d = new Date(ms);
    return pad(d.getUTCFullYear(), 4) + pad(d.getUTCMonth() + 1) + pad(d.getUTCDate()) + "T" + pad(d.getUTCHours()) + pad(d.getUTCMinutes()) + pad(d.getUTCSeconds()) + "Z";
}

// The lines Vesta owns for an event, unfolded.
function eventLines(ev, nowMs) {
    const out = ["DTSTAMP:" + utcValue(nowMs), "SUMMARY:" + escapeText(ev.summary)];
    if (ev.allDay) {
        out.push("DTSTART;VALUE=DATE:" + dateValue(ev.start), "DTEND;VALUE=DATE:" + dateValue(ev.end));
    } else {
        out.push("DTSTART:" + localValue(ev.start), "DTEND:" + localValue(ev.end));
    }
    if (ev.reminder >= 0)
        out.push("BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:" + escapeText(ev.summary), "TRIGGER:-PT" + ev.reminder + "M", "END:VALARM");
    return out;
}

// Splits a line into 75-octet pieces (UTF-8), never inside a character.
function fold(line) {
    const parts = [];
    let cur = "", bytes = 0;
    for (const ch of line) {
        const cp = ch.codePointAt(0);
        const n = cp < 0x80 ? 1 : cp < 0x800 ? 2 : cp < 0x10000 ? 3 : 4;
        const limit = parts.length === 0 ? 75 : 74;
        if (bytes + n > limit) {
            parts.push(cur);
            cur = "";
            bytes = 0;
        }
        cur += ch;
        bytes += n;
    }
    parts.push(cur);
    return parts.join("\r\n ");
}

function join(lines) {
    return lines.map(fold).join("\r\n") + "\r\n";
}

// A new file for an event.
function serialize(ev, nowMs) {
    return join(["BEGIN:VCALENDAR", "VERSION:2.0", "PRODID:-//Vesta//Phone//EN", "BEGIN:VEVENT", "UID:" + ev.uid]
        .concat(eventLines(ev, nowMs), ["END:VEVENT", "END:VCALENDAR"]));
}

// An existing file with the first event's owned lines (and its reminders)
// replaced by `ev`'s; every other line stays as it was.
function update(raw, ev, nowMs) {
    const lines = unfold(raw).filter(l => l !== "");
    const out = [];
    let state = "before", depth = 0;
    for (const line of lines) {
        const p = contentLine(line);
        const name = p ? p.name : "";
        const value = p ? p.value.trim().toUpperCase() : "";
        if (state === "before") {
            out.push(line);
            if (name === "BEGIN" && value === "VEVENT") {
                state = "in";
                out.push.apply(out, eventLines(ev, nowMs));
            }
        } else if (state === "in") {
            if (name === "BEGIN") {
                depth++;
                if (depth === 1 && value === "VALARM")
                    state = "alarm";
                else
                    out.push(line);
            } else if (name === "END") {
                if (depth === 0)
                    state = "after";
                else
                    depth--;
                out.push(line);
            } else if (depth > 0 || OWNED.indexOf(name) === -1) {
                out.push(line);
            }
        } else if (state === "alarm") {
            if (name === "BEGIN")
                depth++;
            else if (name === "END" && --depth === 0)
                state = "in";
        } else {
            out.push(line);
        }
    }
    return join(out);
}

// The events on a local day: all-day ones first, then by start.
function onDay(events, day) {
    const a = new Date(day.getFullYear(), day.getMonth(), day.getDate());
    const b = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1);
    return events.filter(e => e.start < b && (e.end > a || e.end.getTime() === e.start.getTime() && e.start >= a))
        .sort((x, y) => (y.allDay - x.allDay) || (x.start - y.start));
}

// The 42 days shown for a month: from the `firstDow` (0 = Sunday) on or
// before the 1st.
function monthGrid(year, month, firstDow) {
    const offset = (new Date(year, month, 1).getDay() - firstDow + 7) % 7;
    const days = [];
    for (let i = 0; i < 42; i++)
        days.push(new Date(year, month, 1 - offset + i));
    return days;
}

function reminderAt(ev) {
    return ev.reminder < 0 ? -1 : ev.start.getTime() - ev.reminder * 60000;
}

function newUid() {
    let s = "";
    for (let i = 0; i < 16; i++)
        s += Math.floor(Math.random() * 16).toString(16);
    return s + "@vesta";
}

// The calendar folder listed as "path\0contents\0" records.
function splitListing(out) {
    const parts = out.split("\0");
    const files = [];
    for (let i = 0; i + 1 < parts.length; i += 2) {
        if (parts[i] !== "")
            files.push({ path: parts[i], text: parts[i + 1] });
    }
    return files;
}

// Whether `path` is an event file directly in the calendar folder: only
// those are ever written or deleted, whatever a listing said.
function isEventPath(path, dir) {
    const prefix = dir + "/";
    if (!path.startsWith(prefix))
        return false;
    const name = path.slice(prefix.length);
    return name.length > 4 && name.endsWith(".ics") && !/[\/\x00-\x1f]/.test(name);
}

// How long until the reminders need looking at: the next one after
// `lastCheck`, but never more than a minute away (timers stop while the
// machine sleeps, so a long wait could wake up long past a reminder).
function nextCheck(ats, lastCheck, now) {
    let next = now + 60000;
    for (const at of ats) {
        if (at > lastCheck)
            next = Math.min(next, at + 50);
    }
    return Math.max(200, Math.min(60000, next - now));
}

// An event's end from a time of day (minutes after midnight): on the
// start's day, or the next day when that's before the start (22:00 → 1:00).
function endAt(start, minutes) {
    const y = start.getFullYear(), m = start.getMonth(), d = start.getDate();
    const same = new Date(y, m, d, Math.floor(minutes / 60), minutes % 60);
    return same < start ? new Date(y, m, d + 1, Math.floor(minutes / 60), minutes % 60) : same;
}
