import QtQuick
import QtTest

TestCase {
    name: "SpiderMan"

    // Roles the spec sets by hand for the calmer app palette.
    readonly property var overridden: [
        "background", "surface", "surface_dim", "surface_container_lowest",
        "surface_container_low", "surface_container", "surface_container_high",
        "surface_container_highest", "surface_variant", "surface_bright",
        "on_surface", "on_background", "on_surface_variant",
        "primary", "on_primary", "primary_container", "on_primary_container",
        "secondary", "on_secondary", "secondary_container", "on_secondary_container",
        "tertiary", "on_tertiary", "tertiary_container", "on_tertiary_container",
        "error", "on_error", "error_container", "on_error_container",
        "outline", "outline_variant", "shadow", "scrim"
    ]

    function colors() {
        const xhr = new XMLHttpRequest();
        xhr.open("GET", Qt.resolvedUrl("../modes/spiderman/matugen.json"), false);
        xhr.send();
        return JSON.parse(xhr.responseText).colors;
    }

    // matugen refuses a file missing any of the three variants, and the
    // user's templates read both .default and .dark.
    function test_matugenAllRoles() {
        const c = colors();
        for (const role of overridden)
            verify(c[role] !== undefined, role + " missing");
        for (const role in c) {
            const v = c[role];
            verify(v.dark && v.default && v.light, role + " lacks a variant");
            compare(v.default.color, v.dark.color, role);
            compare(v.light.color, v.dark.color, role);
        }
    }

    function test_matugenOverrides() {
        const c = colors();
        compare(c.surface.dark.color, "#0f1a33");
        compare(c.primary.dark.color, "#e23636");
        compare(c.secondary.dark.color, "#ffd23f");
    }

    // `qs.core` only resolves inside Quickshell; point it at core/ instead
    // and build the pack from its source.
    function pack() {
        const url = Qt.resolvedUrl("../modes/spiderman/ModePack.qml");
        const xhr = new XMLHttpRequest();
        xhr.open("GET", url, false);
        xhr.send();
        const src = xhr.responseText.replace("import qs.core", 'import "' + Qt.resolvedUrl("../core") + '"');
        return Qt.createQmlObject(src, this, url);
    }

    function test_packLoads() {
        const p = pack();
        compare(p.name, "spiderman");
        compare(p.displayName, "Spider-Man");
        compare(p.colors.ink, "#0b0b0f");
        compare(p.colors.highlight, "#ffd23f");
        compare(p.wallpapers.folder, "~/Pictures/vesta-modes/spider-man");
        compare(p.wallpapers.first, "wallhaven-21z7w6.jpg");
        compare(p.cursor.theme, "vesta-spider");
        verify(p.matugen.startsWith("/") && p.matugen.endsWith("/modes/spiderman/matugen.json"), p.matugen);
        p.destroy();
    }
}
