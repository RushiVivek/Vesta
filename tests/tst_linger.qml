import QtQuick
import QtTest
import "../core" as Core

TestCase {
    name: "Linger"

    Core.Linger {
        id: linger
        duration: 100
    }

    SignalSpy {
        id: changes
        target: linger
        signalName: "activeChanged"
    }

    // The window must not unmap the instant `when` drops, even for a moment
    // (a false that flips straight back still unmaps it for a frame).
    function test_staysActiveUntilDurationPasses() {
        linger.when = true;
        verify(linger.active);
        changes.clear();
        linger.when = false;
        compare(changes.count, 0);
        verify(linger.active);
        tryCompare(linger, "active", false, 1000);
    }

    function test_reopeningCancelsTheLinger() {
        linger.when = true;
        linger.when = false;
        linger.when = true;
        wait(200);
        verify(linger.active);
        linger.when = false;
        tryCompare(linger, "active", false, 1000);
    }

    // A shorter time asked for by hand never cuts the mode's exits short.
    function test_modeExitIsTheFloor() {
        const l = Qt.createQmlObject('import "../core" as Core; Core.Linger { duration: 50; modeMs: 300; speed: 1 }', this);
        l.when = true;
        l.when = false;
        wait(200);
        verify(l.active, "the mode's 300 ms holds");
        tryCompare(l, "active", false, 1000);
        l.destroy();
    }

    // Slower motion, longer exits: the wait stretches with them.
    function test_slowMotionLingersLonger() {
        const l = Qt.createQmlObject('import "../core" as Core; Core.Linger { duration: 0; modeMs: 300; speed: 0.5 }', this);
        l.when = true;
        l.when = false;
        wait(450);
        verify(l.active, "600 ms at half speed");
        tryCompare(l, "active", false, 1000);
        l.destroy();
    }
}
