.pragma library

// Parsing for the CPU / memory / temperature readings (services/SysStats.qml).

// The machine-wide `cpu ` line of /proc/stat: time spent idle (idle +
// iowait) and in total, in clock ticks since boot. null if it's missing.
function cpuSample(statText) {
    const line = String(statText).split("\n").find(l => l.startsWith("cpu "));
    if (!line)
        return null;
    const ticks = line.trim().split(/\s+/).slice(1).map(Number);
    if (ticks.length < 5 || ticks.some(t => !isFinite(t)))
        return null;
    return { idle: ticks[3] + ticks[4], total: ticks.reduce((a, b) => a + b, 0) };
}

// Busy share (0..1) between two samples; -1 until there are two that moved
// (one read can't tell, and showing 0 % or 100 % then would be a lie).
function cpuPercent(prev, cur) {
    if (!prev || !cur || cur.total <= prev.total)
        return -1;
    return 1 - (cur.idle - prev.idle) / (cur.total - prev.total);
}

// Used = total - available (what apps could still get), in kB.
function memory(meminfoText) {
    const value = key => {
        const m = String(meminfoText).match(new RegExp("^" + key + ":\\s+(\\d+)", "m"));
        return m ? Number(m[1]) : NaN;
    };
    const total = value("MemTotal");
    const available = value("MemAvailable");
    if (!isFinite(total) || !isFinite(available))
        return null;
    return { usedKb: total - available, totalKb: total };
}

// Thermal zones as "<type> <millidegrees>" lines; the CPU package is the
// one worth showing, falling back through less specific sensors. °C, or -1.
function pickTemp(lines) {
    const zones = lines.map(l => String(l).trim().split(/\s+/)).filter(p => p.length === 2 && isFinite(Number(p[1])));
    const prefer = [t => t === "x86_pkg_temp", t => t.startsWith("TCPU"), t => t === "k10temp", t => t === "coretemp", t => t === "acpitz"];
    for (const matches of prefer) {
        const zone = zones.find(z => matches(z[0]));
        if (zone)
            return Math.round(Number(zone[1]) / 1000);
    }
    return zones.length > 0 ? Math.round(Number(zones[0][1]) / 1000) : -1;
}

function memLabel(usedKb, totalKb) {
    const gib = kb => (kb / 1048576).toFixed(1);
    return gib(usedKb) + " / " + gib(totalKb) + " GB";
}
