.pragma library

// The power screen's actions, clockwise round the ring from the top. `key`
// is the letter held to pick it; `icon` a Nerd Font (Material) code point.
var ACTIONS = [
    { id: "lock", key: "l", name: "Lock", icon: 0xF033E },
    { id: "suspend", key: "u", name: "Suspend", icon: 0xF04B2 },
    { id: "hibernate", key: "h", name: "Hibernate", icon: 0xF0717 },
    { id: "shutdown", key: "s", name: "Shut down", icon: 0xF0425 },
    { id: "reboot", key: "r", name: "Reboot", icon: 0xF0709 },
    { id: "logout", key: "e", name: "Log out", icon: 0xF0343 }
];

// Ending the session. hyprshutdown closes the apps cleanly first, then runs
// the --post-cmd once Hyprland has exited.
var DEFAULT_COMMANDS = {
    shutdown: "hyprshutdown -t 'Shutting down...' --post-cmd 'systemctl poweroff'",
    reboot: "hyprshutdown -t 'Restarting...' --post-cmd 'systemctl reboot'",
    logout: "hyprshutdown -t 'Logging out...'"
};

// Index of the action whose letter `text` is (any case), or -1.
function indexForKey(text) {
    const t = String(text ?? "").toLowerCase();
    if (t.length !== 1)
        return -1;
    return ACTIONS.findIndex(a => a.key === t);
}

// The selection after ← / → (or Tab): `dir` 1 is clockwise, -1 back. With
// nothing selected yet (-1) it starts at the top, or the last one going back.
function step(index, dir) {
    const n = ACTIONS.length;
    if (index < 0 || index >= n)
        return dir > 0 ? 0 : n - 1;
    return (index + dir + n) % n;
}

// Where action `index` sits on the ring, as x/y on a unit circle (y down),
// clockwise from the top.
function position(index) {
    const a = -Math.PI / 2 + index * 2 * Math.PI / ACTIONS.length;
    return { x: Math.cos(a), y: Math.sin(a) };
}

// The selection after ↑ (`dir` -1) or ↓ (1): the nearest option straight
// above or below in the same column, else the nearest one diagonally above
// or below, or `index` unchanged when there is none. With nothing selected
// (-1), ↓ picks the top and ↑ the bottom.
function vertical(index, dir) {
    const n = ACTIONS.length;
    if (index < 0 || index >= n) {
        let best = 0;
        for (let i = 1; i < n; i++)
            if (dir * (position(best).y - position(i).y) > 0)
                best = i;
        return best;
    }
    const here = position(index);
    let straight = index, straightGap = Infinity;
    let diagonal = index, diagonalDist = Infinity;
    for (let i = 0; i < n; i++) {
        const p = position(i);
        const gap = dir * (p.y - here.y);
        if (i === index || gap <= 1e-6)
            continue;
        if (Math.abs(p.x - here.x) < 1e-6) {
            if (gap < straightGap) {
                straight = i;
                straightGap = gap;
            }
        } else {
            const dist = Math.hypot(p.x - here.x, p.y - here.y);
            if (dist < diagonalDist) {
                diagonal = i;
                diagonalDist = dist;
            }
        }
    }
    return straight !== index ? straight : diagonal;
}

// The `powerHold` setting (seconds) as milliseconds, kept to 0.2-5 s; junk
// gives the 1 s default.
function holdMs(seconds) {
    const s = Number(seconds);
    if (!isFinite(s))
        return 1000;
    return Math.round(Math.min(5, Math.max(0.2, s)) * 1000);
}

// The command for "shutdown", "reboot" or "logout" (null for anything else):
// the setting `<action>Command`, or the default when it's empty. `testHook`
// (VESTA_POWER_COMMAND) replaces it, with the action appended.
function endCommand(action, s, testHook) {
    if (!DEFAULT_COMMANDS.hasOwnProperty(action))
        return null;
    if (testHook)
        return ["sh", "-c", testHook + " " + action];
    const custom = String(s?.[action + "Command"] ?? "").trim();
    return ["sh", "-c", custom || DEFAULT_COMMANDS[action]];
}
