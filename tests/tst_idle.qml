import QtQuick
import QtTest
import "../services/lib/idle.js" as I

TestCase {
    name: "Idle"

    function settings(overrides) {
        return Object.assign({
            idleAcLock: 10,
            idleBatteryLock: 5,
            idleBatteryScreenOff: 7,
            idleBatterySleep: 15,
            batteryPowerSaverBelow: 20,
            batteryLow: 15,
            batteryCritical: 5
        }, overrides || {});
    }

    function fresh() {
        return { lowDone: false, criticalDone: false, saverDone: false, savedProfile: "" };
    }

    // ── stages ──
    function test_stagesOnAc() {
        compare(I.stages(settings(), false), { lock: 600, screenOff: 0, sleep: 0 });
    }
    function test_stagesOnBattery() {
        compare(I.stages(settings(), true), { lock: 300, screenOff: 420, sleep: 900 });
    }
    function test_stagesNever() {
        compare(I.stages(settings({ idleBatterySleep: 0 }), true).sleep, 0);
        compare(I.stages(settings({ idleAcLock: 0 }), false), { lock: 0, screenOff: 0, sleep: 0 });
    }
    function test_stagesClamp() {
        compare(I.stages(settings({ idleBatteryLock: 5, idleBatteryScreenOff: 3, idleBatterySleep: 4 }), true), { lock: 300, screenOff: 300, sleep: 300 });
    }
    function test_stagesDecimals() {
        compare(I.stages(settings({ idleBatteryLock: 0.2 }), true).lock, 12);
    }

    // ── pause ──
    function test_pause() {
        const base = { caffeine: false, fullscreen: false, smartFullscreen: true, playing: false, smartMedia: false, lidStaysAwake: false };
        const p = c => I.pause(Object.assign({}, base, c));
        compare(p({}), { all: false, sleep: false });
        compare(p({ caffeine: true }), { all: true, sleep: true });
        compare(p({ fullscreen: true }), { all: true, sleep: true });
        compare(p({ fullscreen: true, smartFullscreen: false }), { all: false, sleep: false });
        compare(p({ playing: true }), { all: false, sleep: false });
        compare(p({ playing: true, smartMedia: true }), { all: true, sleep: true });
        compare(p({ lidStaysAwake: true }), { all: false, sleep: true });
    }

    // ── lid ──
    function test_lidDecisionOpen() {
        compare(I.lidDecision({ closed: false, external: false, lidStaysAwake: false }), "none");
    }
    function test_lidDecisionExternal() {
        compare(I.lidDecision({ closed: true, external: true, lidStaysAwake: false }), "none");
    }
    function test_lidDecisionStaysAwake() {
        compare(I.lidDecision({ closed: true, external: false, lidStaysAwake: true }), "lock");
    }
    function test_lidDecisionSleeps() {
        compare(I.lidDecision({ closed: true, external: false, lidStaysAwake: false }), "lock-sleep");
    }

    // ── battery ──
    function step(state, percent, charging, profile, s) {
        return I.batteryStep(state, { percent: percent, charging: charging, profile: profile }, s || settings());
    }

    function test_batteryRulesSequence() {
        let r = step(fresh(), 21, false, "performance");
        compare(r.actions, []);
        r = step(r.state, 20, false, "performance");
        compare(r.actions, ["saver"]);
        r = step(r.state, 15, false, "power-saver");
        compare(r.actions, ["low"]);
        r = step(r.state, 5, false, "power-saver");
        compare(r.actions, ["critical"]);
        r = step(r.state, 6, true, "power-saver");
        compare(r.actions, ["cancelCritical", "restore"]);
        compare(r.restoreTo, "performance");
        compare(r.state.savedProfile, "");
        compare(r.state.lowDone || r.state.criticalDone || r.state.saverDone, false);
    }

    function test_batteryRulesOncePerDischarge() {
        let r = step(fresh(), 19, false, "balanced");
        compare(r.actions, ["saver"]);
        r = step(r.state, 21, false, "power-saver");
        compare(r.actions, []);
        r = step(r.state, 19, false, "power-saver");
        compare(r.actions, []);
    }

    function test_batteryRulesUserChangedProfile() {
        let r = step(fresh(), 20, false, "balanced");
        compare(r.actions, ["saver"]);
        r = step(r.state, 30, true, "performance");
        compare(r.actions, []);
    }

    function test_batteryRulesAlreadySaver() {
        let r = step(fresh(), 20, false, "power-saver");
        compare(r.actions, []);
        r = step(r.state, 30, true, "power-saver");
        compare(r.actions, []);
    }

    function test_batteryRulesDisabled() {
        const s = settings({ batteryLow: 0, batteryPowerSaverBelow: 0, batteryCritical: 0 });
        compare(step(fresh(), 1, false, "balanced", s).actions, []);
    }

    // UPower reports 0 while a battery appears or vanishes: not a reading.
    function test_batteryIgnoresZeroReading() {
        const r = step(fresh(), 0, false, "balanced");
        compare(r.actions, []);
        compare(r.state, fresh());
    }

    // A reading back above critical (a bad one before it) cancels the
    // pending critical action and re-arms it.
    function test_batteryRecoveredReadingCancelsCritical() {
        let r = step(fresh(), 4, false, "power-saver");
        compare(r.actions.indexOf("critical") !== -1, true);
        r = step(r.state, 80, false, "power-saver");
        compare(r.actions, ["cancelCritical"]);
        compare(r.state.criticalDone, false);
        r = step(r.state, 5, false, "power-saver");
        compare(r.actions, ["critical"]);
    }

    // ── sleepCommand ──
    function test_sleepCommand() {
        const s = { suspendCommand: "systemctl suspend", hibernateCommand: " my-hib " };
        compare(I.sleepCommand("suspend", s, ""), ["sh", "-c", "systemctl suspend"]);
        compare(I.sleepCommand("hibernate", s, ""), ["sh", "-c", "my-hib"]);
    }
    function test_sleepCommandEmpty() {
        compare(I.sleepCommand("suspend", { suspendCommand: "  " }, ""), ["sh", "-c", "systemctl suspend"]);
        compare(I.sleepCommand("hibernate", {}, ""), ["sh", "-c", "systemctl hibernate"]);
    }
    function test_sleepCommandTestHook() {
        compare(I.sleepCommand("suspend", { suspendCommand: "x" }, "echo"), ["sh", "-c", "echo suspend"]);
    }
}
