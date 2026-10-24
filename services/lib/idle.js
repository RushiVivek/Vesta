.pragma library

// The decisions behind idle, lid and battery handling (components/idle/).
// Pure, so they're tested on their own (tests/tst_idle.qml).

// When each idle step happens, in seconds from the start of idling (0 = not
// at all). Plugged in there's only the lock: Darwan turns a locked screen
// off itself and a plugged-in laptop doesn't sleep. A step set no later than
// the one before it happens together with it, never before the lock.
function stages(s, onBattery) {
    if (!onBattery)
        return { lock: seconds(s.idleAcLock), screenOff: 0, sleep: 0 };
    const lock = seconds(s.idleBatteryLock);
    let screenOff = seconds(s.idleBatteryScreenOff);
    let sleep = seconds(s.idleBatterySleep);
    let last = lock;
    if (screenOff > 0) {
        screenOff = Math.max(screenOff, last);
        last = screenOff;
    }
    if (sleep > 0)
        sleep = Math.max(sleep, last);
    return { lock: lock, screenOff: screenOff, sleep: sleep };
}

// The command that suspends or hibernates ("suspend" | "hibernate"): the
// user's own from Settings, else systemctl. `testHook` (a dev-only command)
// stands in so tests never sleep the real session.
function sleepCommand(action, s, testHook) {
    if (testHook)
        return ["sh", "-c", testHook + " " + action];
    const custom = String((action === "hibernate" ? s.hibernateCommand : s.suspendCommand) ?? "").trim();
    return ["sh", "-c", custom || "systemctl " + action];
}

function seconds(minutes) {
    const m = Number(minutes);
    return isFinite(m) && m > 0 ? Math.round(m * 60) : 0;
}

// What's on hold: every idle step (caffeine, or smart caffeine seeing a
// fullscreen window / media playing), or only sleeping ("Lid stays awake").
function pause(c) {
    const all = c.caffeine || (c.fullscreen && c.smartFullscreen) || (c.playing && c.smartMedia);
    return { all: !!all, sleep: !!(all || c.lidStaysAwake) };
}

// What a lid state means: nothing while open or driving an external
// monitor; lock only when "Lid stays awake" is on; otherwise lock and sleep.
function lidDecision(c) {
    if (!c.closed || c.external)
        return "none";
    return c.lidStaysAwake ? "lock" : "lock-sleep";
}

// One battery reading → what to do. Each rule fires once per discharge and
// is re-armed by charging. Power saver remembers the profile it replaced and
// gives it back on charging, unless the user changed the profile meanwhile.
// Returns { state, actions, restoreTo }.
function batteryStep(state, b, s) {
    const next = Object.assign({}, state);
    const actions = [];
    let restoreTo = "";
    const below = (limit) => limit > 0 && b.percent <= limit;

    // UPower reports 0 while a battery appears or vanishes: not a reading.
    if (!(b.percent > 0))
        return { state: next, actions: actions, restoreTo: restoreTo };

    if (b.charging) {
        if (state.criticalDone)
            actions.push("cancelCritical");
        if (state.saverDone && state.savedProfile !== "" && b.profile === "power-saver") {
            actions.push("restore");
            restoreTo = state.savedProfile;
        }
        return { state: { lowDone: false, criticalDone: false, saverDone: false, savedProfile: "" }, actions: actions, restoreTo: restoreTo };
    }

    // Back above critical while discharging: the low reading was a bad one
    // (or a charger blip); call off the pending action and re-arm it.
    if (state.criticalDone && s.batteryCritical > 0 && b.percent > s.batteryCritical) {
        next.criticalDone = false;
        actions.push("cancelCritical");
    }

    if (below(s.batteryPowerSaverBelow) && !state.saverDone) {
        next.saverDone = true;
        if (b.profile !== "power-saver") {
            actions.push("saver");
            next.savedProfile = b.profile;
        }
    }
    if (below(s.batteryLow) && !state.lowDone) {
        next.lowDone = true;
        actions.push("low");
    }
    if (below(s.batteryCritical) && !state.criticalDone) {
        next.criticalDone = true;
        actions.push("critical");
    }
    return { state: next, actions: actions, restoreTo: restoreTo };
}
