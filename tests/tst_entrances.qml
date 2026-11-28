import QtQuick
import QtTest
import qs.core
import "../modes/spiderman/entrance"

// Spider-Man's entrances (modes/spiderman/entrance): every one keeps the
// Choreography contract and the plain / instant paths of WebEntrance.
TestCase {
    name: "Entrances"
    when: windowShown
    // A test case is hidden by default, and `visible` reads false under it.
    visible: true
    width: 400
    height: 300

    Component {
        id: splash
        Splash {}
    }
    Component {
        id: netIn
        NetIn {}
    }
    Component {
        id: phoneYank
        PhoneYank {}
    }

    // A target filling the window with a body inside, as the surfaces have.
    Component {
        id: stage
        Item {
            width: 400
            height: 300
            visible: false
            opacity: 0
            readonly property Item body: inner
            Item {
                id: inner
                x: 50
                y: 50
                width: 300
                height: 200
            }
        }
    }

    function make(component) {
        const target = stage.createObject(this);
        const c = component.createObject(this);
        c.body = target.body;
        c.target = target;
        Sounds.played = [];
        return { c: c, target: target, body: target.body };
    }

    function done(c) {
        wait(30);
        tryCompare(c, "running", false, 3000);
    }

    function settledOpen(s) {
        compare(s.target.visible, true);
        compare(s.target.opacity, 1);
        compare(s.body.scale, 1);
        compare(s.body.rotation, 0);
        compare(s.body.opacity, 1);
        compare(s.body.transform.length, 0);
    }

    function free(s) {
        s.c.destroy();
        s.target.destroy();
    }

    // Every entrance: opens with `sounds` (and closes silently), reverses midway,
    // takes the plain path on a swap, vanishes for a shot, and leaves the
    // body untouched when it goes away mid-play.
    function checkEntrance(component, sounds) {
        let s = make(component);
        s.c.shown = true;
        compare(s.target.visible, true);
        done(s.c);
        settledOpen(s);
        compare(s.c.target.y, 0);
        compare(Sounds.played, sounds);
        s.c.shown = false;
        done(s.c);
        compare(s.target.visible, false);
        compare(Sounds.played, sounds);
        free(s);

        // Closed midway through the entrance, and opened midway through the exit.
        s = make(component);
        s.c.shown = true;
        wait(200);
        s.c.shown = false;
        done(s.c);
        compare(s.target.visible, false);
        s.c.shown = true;
        done(s.c);
        s.c.shown = false;
        wait(200);
        s.c.shown = true;
        done(s.c);
        settledOpen(s);
        free(s);

        // A swap: the plain fade, the body never scaled or turned, no sound.
        s = make(component);
        let touched = false;
        s.body.scaleChanged.connect(() => touched = true);
        s.body.rotationChanged.connect(() => touched = true);
        s.c.reason = "swap";
        s.c.shown = true;
        done(s.c);
        settledOpen(s);
        s.c.shown = false;
        done(s.c);
        compare(s.target.visible, false);
        compare(touched, false);
        compare(Sounds.played, []);
        free(s);

        // A shot: gone at once.
        s = make(component);
        s.c.shown = true;
        done(s.c);
        s.c.reason = "shot";
        s.c.shown = false;
        compare(s.target.visible, false);
        compare(s.target.opacity, 0);
        free(s);

        // Tab flipped back and forth mid-entrance: ends upright and opaque.
        s = make(component);
        s.c.shown = true;
        wait(200);
        s.c.reason = "swap";
        s.c.shown = false;
        s.c.shown = true;
        done(s.c);
        settledOpen(s);
        free(s);

        // Destroyed mid-entrance (a mode switch): the body is left as found.
        s = make(component);
        s.c.shown = true;
        wait(200);
        s.c.destroy();
        wait(0);
        compare(s.body.scale, 1);
        compare(s.body.rotation, 0);
        compare(s.body.opacity, 1);
        compare(s.body.transform.length, 0);
        s.target.destroy();
    }

    function test_splash() {
        // The grid opens often: no sound (the user's call).
        checkEntrance(splash, []);
    }

    function test_netIn() {
        checkEntrance(netIn, ["thwip"]);
    }

    // The net is drawn under the wallpapers and the bars beside them (the
    // body's siblings), not over them.
    function test_netUnderPanels() {
        const s = make(netIn);
        compare(s.c.net.parent, s.body.parent);
        verify(s.c.net.z < s.body.z);
        free(s);
    }

    // The net is only there while the wallpapers land: it fades soon after.
    function test_netGone() {
        const s = make(netIn);
        s.c.shown = true;
        tryVerify(() => s.c.net.opacity > 0, 500);
        tryCompare(s.c.net, "opacity", 0, 1000);
        free(s);
    }

    function test_phoneYank() {
        checkEntrance(phoneYank, ["thwip"]);
    }

    // Pinning and unpinning: the phone moves as Normal's does (it lifts),
    // no tumble, no sound.
    function test_dockPlain() {
        const s = make(phoneYank);
        let touched = false;
        s.body.scaleChanged.connect(() => touched = true);
        s.c.reason = "dock";
        s.c.shown = true;
        wait(60);
        verify(s.target.y > 0);
        compare(s.body.transform.length, 0);
        done(s.c);
        settledOpen(s);
        s.c.shown = false;
        done(s.c);
        compare(s.target.visible, false);
        compare(touched, false);
        compare(Sounds.played, []);
        free(s);
    }
}
