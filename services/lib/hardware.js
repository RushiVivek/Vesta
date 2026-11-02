.pragma library

// Parsing for the system monitor's Hardware page (services/Hardware.qml).
// lib/hardware.sh prints one reading per line:
//   hwmon <sensor name> <file> <value>      every temp*_input and fan*_input
//   gpu <runtime_status> | gpu none         the NVIDIA card, without waking it
//   df <source> <mount> <usedKb> <totalKb>  each real filesystem

function parseHardware(text) {
    const out = { cpuTemp: -1, fans: [], nvmeTemp: -1, gpu: "none", disks: [] };
    const hw = {};
    const disks = {};
    for (const line of String(text ?? "").split("\n")) {
        const f = line.trim().split(/\s+/);
        if (f[0] === "hwmon" && f.length === 4 && isFinite(Number(f[3]))) {
            hw[f[1] + " " + f[2]] = Number(f[3]);
            if (/^fan\d+_input$/.test(f[2]) && Number(f[3]) > 0)
                out.fans.push(Number(f[3]));
        } else if (f[0] === "gpu" && f.length === 2) {
            out.gpu = f[1] === "none" ? "none" : f[1] === "suspended" ? "asleep" : "awake";
        } else if (f[0] === "df" && f.length === 5) {
            const d = { mount: f[2], usedKb: Number(f[3]), totalKb: Number(f[4]) };
            // A filesystem mounted twice (bind mounts, btrfs subvolumes)
            // shows once, under its shortest path.
            const known = disks[f[1]];
            if (isFinite(d.usedKb) && isFinite(d.totalKb) && (!known || d.mount.length < known.mount.length))
                disks[f[1]] = d;
        }
    }
    const c = v => v === undefined ? -1 : Math.round(v / 1000);
    out.cpuTemp = c(hw["coretemp temp1_input"] ?? hw["k10temp temp1_input"]);
    out.nvmeTemp = c(hw["nvme temp1_input"]);
    out.disks = Object.keys(disks).map(k => disks[k]);
    return out;
}

// nvidia-smi's csv: utilization, temperature, VRAM used, VRAM total. null for
// anything else (an error message, [N/A]).
function parseNvidia(text) {
    const f = String(text ?? "").split("\n")[0].split(",").map(s => s.trim());
    if (f.length !== 4 || f.some(s => s === "" || !isFinite(Number(s))))
        return null;
    return { util: Number(f[0]), temp: Number(f[1]), vramUsedMb: Number(f[2]), vramTotalMb: Number(f[3]) };
}

// Mean of /proc/cpuinfo's `cpu MHz` lines, or -1.
function cpuMhz(text) {
    const v = [];
    const re = /^cpu MHz\s*:\s*([\d.]+)/gm;
    let m;
    while ((m = re.exec(String(text ?? ""))) !== null)
        v.push(Number(m[1]));
    return v.length === 0 ? -1 : Math.round(v.reduce((a, b) => a + b, 0) / v.length);
}

function swap(meminfoText) {
    const value = key => {
        const m = String(meminfoText).match(new RegExp("^" + key + ":\\s+(\\d+)", "m"));
        return m ? Number(m[1]) : NaN;
    };
    const total = value("SwapTotal"), free = value("SwapFree");
    if (!isFinite(total) || !isFinite(free))
        return null;
    return { usedKb: total - free, totalKb: total };
}

// A new array with value appended, keeping the last `max`.
function pushHistory(list, value, max) {
    const keep = max ?? 60;
    return list.concat([value]).slice(-keep);
}

// When a temperature turns the urgent colour.
function isHot(kind, celsius) {
    return celsius >= (kind === "cpu" ? 85 : 80);
}
