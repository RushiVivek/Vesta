.pragma library

// Reading KDE Connect's command-line answers for the phone's Phone app.

// `kdeconnect-cli -a --id-name-only`: "<id> <name with spaces>" per paired,
// reachable device. Anything else (a "0 devices found" line, a bare id) is
// skipped.
function parseDevices(text) {
    const out = [];
    for (const line of String(text ?? "").split("\n")) {
        const m = /^([\w-]{8,})\s+(\S.*?)\s*$/.exec(line);
        if (m)
            out.push({ id: m[1], name: m[2] });
    }
    return out;
}

// `busctl --user get-property … battery charge isCharging`: "i 18\nb false".
// KDE Connect reports -1 when the phone hasn't said yet. null when unknown.
function parseBattery(text) {
    const m = /^i (-?\d+)\s*\nb (true|false)\s*$/.exec(String(text ?? "").trim());
    if (!m || parseInt(m[1], 10) < 0)
        return null;
    return { charge: parseInt(m[1], 10), charging: m[2] === "true" };
}
