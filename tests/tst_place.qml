import QtQuick
import QtTest
import "../core/lib/place.js" as Place

// Where a panel sits inside a full-screen layer, by the layer shell's own
// rules (core/lib/place.js).
TestCase {
    name: "Place"

    function test_topRight() {
        compare(Place.rect(1920, 1080, { top: true, right: true, mt: 44, mr: 12, w: 360, h: 500 }), { x: 1548, y: 44, w: 360, h: 500 });
    }

    // No edge: centred on the output.
    function test_centred() {
        compare(Place.rect(1920, 1080, { w: 760, h: 520 }), { x: 580, y: 280, w: 760, h: 520 });
    }

    function test_bottomCentre() {
        compare(Place.rect(1920, 1080, { bottom: true, mb: 80, w: 380, h: 64 }), { x: 770, y: 936, w: 380, h: 64 });
    }

    // Both edges of an axis and no size: stretched between the margins.
    function test_bothEdgesStretch() {
        compare(Place.rect(1920, 1080, { left: true, right: true, top: true, ml: 8, mr: 8, mt: 8, w: 0, h: 100 }), { x: 8, y: 8, w: 1904, h: 100 });
    }

    // Bar at the bottom, a mode's gap: the panel sits clear of the bar and
    // the gap, opening from the bottom edge.
    function test_bottomBarHangGap() {
        const barH = 36, gap = 24;
        const r = Place.rect(1920, 1080, { bottom: true, right: true, mb: barH + 4 + gap, mr: 12, w: 360, h: 500 });
        compare(r.y + r.h, 1080 - barH - 24 - 4);
    }

    // The screen under the bar (a full-screen view that fills it).
    function test_underBar() {
        compare(Place.underBar(1920, 1080, "top", 36), { x: 0, y: 36, w: 1920, h: 1044 });
        compare(Place.underBar(1920, 1080, "bottom", 36), { x: 0, y: 0, w: 1920, h: 1044 });
        compare(Place.underBar(1920, 1080, "top", 0), { x: 0, y: 0, w: 1920, h: 1080 });
    }

    // The screen minus what panels reserve ([left, top, right, bottom], as
    // Hyprland reports it): the bar, a docked phone.
    function test_usable() {
        compare(Place.usable(1920, 1080, [0, 36, 424, 0]), { x: 0, y: 36, w: 1496, h: 1044 });
        compare(Place.usable(1920, 1080, null), { x: 0, y: 0, w: 1920, h: 1080 });
    }
}
