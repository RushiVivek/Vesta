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
}
