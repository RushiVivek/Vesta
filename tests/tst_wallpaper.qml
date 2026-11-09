import QtQuick
import QtTest
import "../services/lib/wallpaper.js" as W

TestCase {
    name: "Wallpaper"

    function wh(extra) {
        return Object.assign({ categories: "111", purity: "100", sorting: "toplist", topRange: "1M", ratios: "", atleast: "" }, extra || {});
    }

    // ── normalize ──
    function test_normalizeDefaults() {
        compare(W.normalize(null), W.DEFAULTS);
        compare(W.normalize(undefined), W.DEFAULTS);
        verify(W.normalize(null) !== W.DEFAULTS);
    }
    function test_normalizeJunk() {
        let s = W.normalize({ profiles: "x", activeProfile: "Nope", style: "wobble", defaultFit: 3,
                              githubRepos: [{ repo: "bad repo" }, { repo: "a/b.c", folder: "x" }, { repo: "c/d" }] });
        compare(s.profiles.map(p => [p.name, p.folder]), [["Default", "~/Pictures/wallpapers"]]);
        compare(s.activeProfile, "Default");
        compare(s.style, "flat");
        compare(s.defaultFit, "fill");
        compare(s.githubRepos, [{ repo: "a/b.c", folder: "x" }, { repo: "c/d", folder: "" }]);
    }
    function test_normalizeProfiles() {
        let s = W.normalize({ profiles: [{ name: "A", folder: "/a" }, { name: "A", folder: "/b" }, { name: "", folder: "/c" },
                                         { name: "B", folder: "" }, { name: "C", folder: "/c" }], activeProfile: "Zed" });
        compare(s.profiles.map(p => [p.name, p.folder]), [["A", "/a"], ["C", "/c"]]);
        compare(s.activeProfile, "A");
        s = W.normalize({ profiles: [{ name: "A", folder: "/a" }, { name: "B", folder: "/b" }], activeProfile: "B" });
        compare(s.activeProfile, "B");
        compare(W.normalize({ profiles: [] }).profiles, W.DEFAULTS.profiles);
    }

    // ── per-profile settings ──
    function two(extraA, extraB) {
        return { profiles: [{ name: "A", folder: "/a", settings: extraA }, { name: "B", folder: "/b", settings: extraB }] };
    }
    function test_migratesFlatFile() {
        const old = { profiles: [{ name: "Default", folder: "/d" }, { name: "Play", folder: "/p" }], activeProfile: "Default",
                      style: "deck", miniStrip: false, sort: "newest", defaultFit: "center",
                      wallhaven: { sorting: "random", purity: "110" }, githubRepos: [{ repo: "a/b", folder: "x" }],
                      wallpaperCommand: "echo {}", closeOnSet: false, wallhavenApiKey: "k", githubToken: "t" };
        const s = W.normalize(old);
        const want = { style: "deck", miniStrip: false, sort: "newest", defaultFit: "center",
                       wallhaven: wh({ sorting: "random", purity: "110" }), githubRepos: [{ repo: "a/b", folder: "x" }] };
        compare(s.profiles[0].settings, want);
        compare(s.profiles[1].settings, want);
        compare(s.style, "deck");
        compare(s.wallhaven, want.wallhaven);
        compare(s.wallpaperCommand, "echo {}");
        compare(s.closeOnSet, false);
        compare(s.wallhavenApiKey, "k");
        compare(s.githubToken, "t");
        // Each profile its own copy.
        verify(s.profiles[0].settings.wallhaven !== s.profiles[1].settings.wallhaven);
    }
    function test_profileIsolation() {
        const raw = two({ style: "arc", wallhaven: wh({ sorting: "hot" }), githubRepos: [{ repo: "a/a", folder: "" }] },
                        { style: "slices", miniStrip: false, wallhaven: wh({ purity: "010" }), githubRepos: [{ repo: "b/b", folder: "w" }] });
        raw.activeProfile = "A";
        let s = W.normalize(raw);
        compare(s.style, "arc");
        compare(s.miniStrip, true);
        compare(s.wallhaven.sorting, "hot");
        compare(s.githubRepos, [{ repo: "a/a", folder: "" }]);
        raw.activeProfile = "B";
        s = W.normalize(raw);
        compare(s.style, "slices");
        compare(s.miniStrip, false);
        compare(s.wallhaven, wh({ purity: "010" }));
        compare(s.githubRepos, [{ repo: "b/b", folder: "w" }]);
        compare(s.profiles[0].settings.style, "arc");
    }
    function test_perProfileJunkFallsBack() {
        // To the old top-level value when that is valid, else the default.
        const raw = two({ style: "wobble", sort: 4, wallhaven: "x", githubRepos: "y", miniStrip: "no" },
                        { style: "wobble", defaultFit: "huge" });
        raw.style = "cover";
        raw.sort = "zzz";
        raw.githubRepos = [{ repo: "o/r" }];
        const s = W.normalize(raw);
        compare(s.profiles[0].settings.style, "cover");
        compare(s.profiles[0].settings.sort, "name");
        compare(s.profiles[0].settings.miniStrip, true);
        compare(s.profiles[0].settings.wallhaven, wh());
        compare(s.profiles[0].settings.githubRepos, [{ repo: "o/r", folder: "" }]);
        compare(s.profiles[1].settings.defaultFit, "fill");
        compare(W.normalize(two("junk", null)).profiles[1].settings, W.DEFAULTS.profiles[0].settings);
    }
    function test_addProfileCopiesSettings() {
        const from = W.normalize(two({ style: "deck", githubRepos: [{ repo: "a/b", folder: "" }] }, {})).profiles[0].settings;
        const r = W.addProfile([{ name: "A", folder: "/a", settings: from }], "N", "/n", from);
        compare(r.error, "");
        compare(r.list[1].settings, from);
        verify(r.list[1].settings !== from);
        verify(r.list[1].settings.githubRepos !== from.githubRepos);
        verify(r.list[1].settings.wallhaven !== from.wallhaven);
    }
    function test_renameAndRefolderKeepSettings() {
        const l = [{ name: "A", folder: "/a", settings: { style: "arc" } }, { name: "B", folder: "/b" }];
        compare(W.renameProfile(l, "A", "C").list[0], { name: "C", folder: "/a", settings: { style: "arc" } });
        compare(W.refolderProfile(l, "A", "/z")[0], { name: "A", folder: "/z", settings: { style: "arc" } });
        compare(W.refolderProfile(l, "A", "/z")[1], l[1]);
    }
    function test_applyChangeRoutesProfileKeys() {
        const s = W.normalize(Object.assign(two({ style: "arc" }, { style: "deck" }), { activeProfile: "B" }));
        const out = W.applyChange(s, { style: "flat", closeOnSet: false, wallhaven: wh({ sorting: "views" }) });
        compare(out.profiles[1].settings.style, "flat");
        compare(out.profiles[1].settings.wallhaven.sorting, "views");
        compare(out.profiles[0].settings.style, "arc");
        compare(out.profiles[0].settings.wallhaven.sorting, "toplist");
        compare(out.closeOnSet, false);
        // A switch and a change together: the change lands in the new one.
        const out2 = W.applyChange(s, { activeProfile: "A", sort: "colour" });
        compare(out2.activeProfile, "A");
        compare(out2.profiles[0].settings.sort, "colour");
        compare(out2.profiles[1].settings.sort, "name");
    }
    function test_writerHasNoTopLevelProfileKeys() {
        const old = { style: "deck", wallhaven: { sorting: "hot" }, githubRepos: [{ repo: "a/b" }], closeOnSet: false };
        const out = W.applyChange(W.normalize(old), { wallpaperCommand: "echo {}" });
        for (const k of W.PROFILE_KEYS)
            verify(!(k in out), k);
        compare(out.closeOnSet, false);
        compare(out.wallpaperCommand, "echo {}");
        compare(out.profiles[0].settings.style, "deck");
        compare(W.forDisk(W.normalize({})).style, undefined);
        // Read back, it is the same settings.
        compare(W.normalize(out).style, "deck");
        compare(W.normalize(out).githubRepos, [{ repo: "a/b", folder: "" }]);
    }
    function test_normalizeWallhaven() {
        let s = W.normalize({ wallhaven: { sorting: "random", purity: 5, topRange: "1w", bogus: 1 }, closeOnSet: false, miniStrip: "yes" });
        compare(s.wallhaven, wh({ sorting: "random", topRange: "1w" }));
        compare(s.closeOnSet, false);
        compare(s.miniStrip, true);
    }

    // ── command ──
    function test_expandHome() {
        compare(W.expandHome("~/x/y", "/home/u"), "/home/u/x/y");
        compare(W.expandHome("/a/~b", "/home/u"), "/a/~b");
        compare(W.expandHome("~", "/home/u"), "/home/u");
    }
    function test_commandQuotesPath() {
        compare(W.commandFor("awww img --resize {fit} {}", "/w/it's $x.jpg", "fit"), "awww img --resize fit '/w/it'\\''s $x.jpg'");
    }
    function test_commandAppendsPath() {
        compare(W.commandFor("swww img", "/a.png", "fill"), "swww img '/a.png'");
    }
    function test_fitArg() {
        compare(W.fitArg("fill"), "crop");
        compare(W.fitArg("fit"), "fit");
        compare(W.fitArg("stretch"), "stretch");
        compare(W.fitArg("center"), "no");
        compare(W.fitArg("zzz"), "crop");
    }
    function test_kinds() {
        verify(W.isVideo("a.MP4"));
        verify(!W.isVideo("a.png"));
        verify(W.isAnimated("a.gif"));
        verify(!W.isAnimated("a.webp"));
        verify(W.isWallpaper("a.WebP"));
        verify(W.isWallpaper("a.mkv"));
        verify(W.isWallpaper("a.gif"));
        verify(!W.isWallpaper("a.txt"));
        verify(!W.isWallpaper("png"));
    }

    // ── sort ──
    function test_sortName() {
        let r = W.sortItems([{ name: "b.png" }, { name: "A.png" }, { name: "a.png" }], "name", {});
        compare(r.map(x => x.name), ["A.png", "a.png", "b.png"]);
    }
    function test_sortNewest() {
        let items = [{ name: "a", mtime: 1 }, { name: "b", mtime: 5 }];
        compare(W.sortItems(items, "newest", {}).map(x => x.name), ["b", "a"]);
        compare(items[0].name, "a");
    }
    function test_sortColour() {
        let items = [{ name: "g", path: "/g" }, { name: "u", path: "/u" }, { name: "b", path: "/b" }, { name: "r", path: "/r" }];
        let hues = { "/g": { h: 10, s: 0.05 }, "/b": { h: 240, s: 0.8 }, "/r": { h: 0, s: 0.9 } };
        compare(W.sortItems(items, "colour", hues).map(x => x.name), ["r", "b", "g", "u"]);
    }
    function test_hueOf() {
        compare(W.hueOf(255, 0, 0).h, 0);
        compare(W.hueOf(0, 255, 0).h, 120);
        compare(W.hueOf(0, 0, 255).h, 240);
        compare(W.hueOf(128, 128, 128).s, 0);
        fuzzyCompare(W.hueOf(255, 0, 0).s, 1, 0.001);
    }

    // ── profiles ──
    function test_profileOps() {
        let l = [{ name: "A", folder: "/a" }];
        compare(W.addProfile(l, "A", "/x").error, "exists");
        compare(W.addProfile(l, " ", "/x").error, "empty");
        let r = W.addProfile(l, "B", "/b");
        compare(r.error, "");
        compare(r.list, [{ name: "A", folder: "/a" }, { name: "B", folder: "/b" }]);
        compare(l.length, 1);
        compare(W.removeProfile(l, "A").error, "last");
        compare(W.removeProfile(r.list, "A").list, [{ name: "B", folder: "/b" }]);
        compare(W.renameProfile(r.list, "A", "B").error, "exists");
        compare(W.renameProfile(r.list, "A", "").error, "empty");
        compare(W.renameProfile(r.list, "A", "C").list[0], { name: "C", folder: "/a" });
    }
    function test_renameKeys() {
        let r = W.renameKeys({ A: ["/x", "/y"], B: ["/y", "/z"] }, { "A|u1": "/x", "AB|u2": "/q", "B|u3": "/z" }, "A", "C");
        compare(r.favourites, { B: ["/y", "/z"], C: ["/x", "/y"] });
        compare(r.remoteFiles, { "C|u1": "/x", "AB|u2": "/q", "B|u3": "/z" });
        r = W.renameKeys({ A: ["/x", "/y"], B: ["/y", "/z"] }, {}, "A", "B");
        compare(r.favourites, { B: ["/y", "/z", "/x"] });
        compare(W.renameKeys({ A: ["/x"] }, { "A|u": "/x" }, "A", "A").favourites, { A: ["/x"] });
    }
    function test_nextSource() {
        let s = ["folder", "favourites", "wallhaven", "github"];
        compare(W.nextSource(s, "folder", 1), "favourites");
        compare(W.nextSource(s, "github", 1), "folder");
        compare(W.nextSource(s, "folder", -1), "github");
        // [ and ] cycle the profile names the same way.
        compare(W.nextSource(["A", "B", "C"], "C", 1), "A");
        compare(W.nextSource(["A", "B", "C"], "A", -1), "C");
    }

    // ── wallhaven ──
    function test_wallhavenUrl() {
        let f = wh({ purity: "111", sorting: "random", ratios: "16x9", atleast: "1920x1080" });
        let u = W.wallhavenUrl(f, "", "cat dog", 1, "abc");
        verify(u.indexOf("https://wallhaven.cc/api/v1/search?") === 0);
        verify(u.indexOf("purity=100") >= 0);
        verify(u.indexOf("apikey") < 0);
        verify(u.indexOf("topRange") < 0);
        verify(u.indexOf("seed") < 0);
        verify(u.indexOf("ratios=16x9") >= 0);
        verify(u.indexOf("atleast=1920x1080") >= 0);
        verify(u.indexOf("q=cat%20dog") >= 0);
        verify(u.indexOf("page=1") >= 0);
        u = W.wallhavenUrl(f, "KEY", "", 2, "abc");
        verify(u.indexOf("purity=111") >= 0);
        // The key goes in a header, never in the address.
        verify(u.indexOf("apikey") < 0);
        verify(u.indexOf("KEY") < 0);
        verify(u.indexOf("seed=abc") >= 0);
        verify(u.indexOf("q=") < 0);
        u = W.wallhavenUrl(wh(), "", "", 2, "abc");
        verify(u.indexOf("topRange=1M") >= 0);
        verify(u.indexOf("seed") < 0);
    }
    function test_parseWallhaven() {
        let text = JSON.stringify({ data: [
            { id: "abc", path: "https://w.wallhaven.cc/full/ab/wallhaven-abc.jpg", resolution: "1920x1080", file_size: 100, file_type: "image/jpeg",
              thumbs: { large: "https://th/l1.jpg", original: "https://th/o1.jpg", small: "https://th/s1.jpg" } },
            { id: "def", path: "https://w.wallhaven.cc/full/de/wallhaven-def.png", resolution: "3840x2160", file_size: 200, file_type: "image/png",
              thumbs: { large: "https://th/l2.jpg", original: "https://th/o2.jpg", small: "https://th/s2.jpg" } }
        ], meta: { current_page: 1, last_page: 7, seed: "xyz" } });
        let r = W.parseWallhaven(text);
        compare(r.items.length, 2);
        // "original" keeps the picture's shape; "large" is always cut to 16:9.
        compare(r.items[0], { id: "abc", url: "https://w.wallhaven.cc/full/ab/wallhaven-abc.jpg", thumb: "https://th/o1.jpg",
                              name: "wallhaven-abc.jpg", resolution: "1920x1080", size: 100, remote: "wallhaven" });
        compare(r.lastPage, 7);
        compare(r.seed, "xyz");
        verify(W.parseWallhaven("garbage").error !== undefined);
        verify(W.parseWallhaven('{"error":"x"}').error !== undefined);
    }

    // ── github ──
    function tree() {
        return JSON.stringify({ sha: "s", truncated: false, tree: [
            { path: "README.md", type: "blob", size: 1 },
            { path: "Desktop Wallpapers", type: "tree" },
            { path: "Desktop Wallpapers/a.png", type: "blob", size: 5 },
            { path: "Desktop Wallpapers/Nature/b one.jpg", type: "blob", size: 5 },
            { path: "Desktop Wallpapers/Nature/notes.txt", type: "blob", size: 5 },
            { path: "Desktop Wallpapers/Abstract/Deep/c.webp", type: "blob", size: 5 },
            { path: "Desktop Wallpapers/Nature/sub", type: "tree" },
            { path: "Phone/d.png", type: "blob", size: 5 },
            { path: "top.jpg", type: "blob", size: 5 }
        ] });
    }
    function test_githubTree() {
        let r = W.parseGithubTree(tree(), "Desktop Wallpapers");
        compare(r.items.map(x => x.path), ["Desktop Wallpapers/a.png", "Desktop Wallpapers/Nature/b one.jpg", "Desktop Wallpapers/Abstract/Deep/c.webp"]);
        compare(r.items[1].name, "b one.jpg");
        compare(r.items[1].folder, "Nature");
        compare(r.items[0].folder, "");
        compare(r.folders, ["Abstract", "Nature"]);
        compare(r.truncated, false);
        r = W.parseGithubTree(tree(), "");
        compare(r.items.length, 5);
        compare(r.folders, ["Desktop Wallpapers", "Phone"]);
        r = W.parseGithubTree(tree(), "Desktop Wallpapers/Nature");
        compare(r.items.length, 1);
        compare(r.folders, []);
    }
    function test_githubError() {
        compare(W.parseGithubTree('{"message":"API rate limit exceeded for 1.2.3.4.","documentation_url":"x"}', "").error, "rate-limit");
        compare(W.parseGithubTree('{"message":"Not Found"}', "").error, "not-found");
        compare(W.parseGithubTree("garbage", "").error, "bad-reply");
        compare(W.parseGithubTree('{"sha":"x"}', "").error, "bad-reply");
    }
    function test_rawUrlEncodes() {
        compare(W.rawUrl("o/r", "A B/c#d.png"), "https://raw.githubusercontent.com/o/r/HEAD/A%20B/c%23d.png");
        compare(W.githubTreeUrl("o/r"), "https://api.github.com/repos/o/r/git/trees/HEAD?recursive=1");
    }
    function test_filterByName() {
        let items = [{ name: "Cat.png", folder: "Pets" }, { name: "x.png", folder: "Cats" }, { name: "y.png", folder: "" }];
        compare(W.filterByName(items, "cat").length, 2);
        compare(W.filterByName(items, "").length, 3);
        compare(W.filterByName(items, "zzz").length, 0);
    }
    // Image sources: a path with #, ? or spaces must still name the file.
    function test_fileUrl() {
        compare(W.fileUrl("/home/u/a b/c#1?.png"), "file:///home/u/a%20b/c%231%3F.png");
        compare(W.fileUrl(""), "");
    }

    // ── mode profiles ──
    readonly property var spidey: [{ name: "Spider-Man", folder: "~/sp" }]
    function own() {
        return W.normalize({ profiles: [{ name: "Default", folder: "/d", settings: { style: "glass" } }, { name: "Art", folder: "/a" }], activeProfile: "Art" });
    }
    function test_modeProfilesAppended() {
        const s = W.withModeProfiles(own(), spidey, "", "");
        compare(s.profiles.map(p => [p.name, p.folder, !!p.fixed]), [["Default", "/d", false], ["Art", "/a", false], ["Spider-Man", "~/sp", true]]);
        // A mode profile shares the look settings of the user's active one.
        compare(s.profiles[2].settings, s.profiles[1].settings);
        verify(s.profiles[2].settings !== s.profiles[1].settings);
    }
    function test_modeProfileActiveInMode() {
        const s = W.withModeProfiles(own(), spidey, "", "Spider-Man");
        compare(s.activeProfile, "Spider-Man");
        compare(s.realActive, "Art");
    }
    function test_pickWinsInMode() {
        compare(W.withModeProfiles(own(), spidey, "Default", "Spider-Man").activeProfile, "Default");
        // A pick that no longer exists is ignored.
        compare(W.withModeProfiles(own(), spidey, "Gone", "Spider-Man").activeProfile, "Spider-Man");
    }
    function test_normalKeepsOwnActive() {
        const s = W.withModeProfiles(own(), spidey, "", "");
        compare(s.activeProfile, "Art");
        compare(s.realActive, "Art");
    }
    function test_modeProfileNameClash() {
        const mine = W.normalize({ profiles: [{ name: "Spider-Man", folder: "/mine" }] });
        const s = W.withModeProfiles(mine, spidey, "", "Spider-Man");
        compare(s.profiles.map(p => p.name), ["Spider-Man", "Spider-Man (mode)"]);
        compare(s.profiles[1].folder, "~/sp");
        // In the mode, the mode's own profile opens, not the user's namesake.
        compare(s.activeProfile, "Spider-Man (mode)");
    }
    // The profile editor saves the list it shows; mode profiles must never
    // reach the file through it.
    function test_modeProfilesNeverWritten() {
        const s = W.withModeProfiles(own(), spidey, "Spider-Man", "Spider-Man");
        const disk = W.forDisk(W.applyChange(own(), { profiles: W.ownProfiles(s.profiles), style: "x" }));
        compare(disk.profiles.map(p => p.name), ["Default", "Art"]);
        verify(disk.profiles.every(p => p.fixed === undefined));
        compare(disk.activeProfile, "Art");
    }

    // ── hidden profiles ──
    function secret() {
        return W.normalize({ profiles: [{ name: "A", folder: "/a", settings: { style: "arc" } },
                                        { name: "S", folder: "/s", hidden: true, settings: { style: "deck" } },
                                        { name: "B", folder: "/b" }], activeProfile: "A" });
    }
    function test_hiddenKeptOnlyWhenTrue() {
        const s = W.normalize({ profiles: [{ name: "A", folder: "/a", hidden: "yes" }, { name: "S", folder: "/s", hidden: true }] });
        compare(s.profiles[0].hidden, undefined);
        compare(s.profiles[1].hidden, true);
        compare(W.forDisk(s).profiles[1].hidden, true);
    }
    // The file never opens on a hidden profile.
    function test_hiddenNeverTheSavedActive() {
        const s = W.normalize({ profiles: [{ name: "S", folder: "/s", hidden: true }, { name: "A", folder: "/a" }], activeProfile: "S" });
        compare(s.activeProfile, "A");
        // All hidden: the first shows again, so there is always one to open.
        const all = W.normalize({ profiles: [{ name: "S", folder: "/s", hidden: true }, { name: "T", folder: "/t", hidden: true }] });
        compare(all.profiles[0].hidden, undefined);
        compare(all.activeProfile, "S");
    }
    function test_visibleProfiles() {
        compare(W.visibleProfiles(secret().profiles).map(p => p.name), ["A", "B"]);
    }
    // Only an exact name (spaces around ignored) of a hidden one opens it.
    function test_hiddenNamed() {
        const l = secret().profiles;
        compare(W.hiddenNamed(l, " S "), "S");
        compare(W.hiddenNamed(l, "s"), "");
        compare(W.hiddenNamed(l, "A"), "");
        compare(W.hiddenNamed(l, ""), "");
    }
    // Picked for the session: its own look, and edits go to it.
    function test_hiddenPickUsesItsOwnSettings() {
        const s = W.withModeProfiles(secret(), [], "S", "");
        compare(s.activeProfile, "S");
        compare(s.realActive, "S");
        compare(s.style, "deck");
        const disk = W.applyChange(secret(), { style: "slices" }, s.realActive);
        compare(disk.profiles[1].settings.style, "slices");
        compare(disk.profiles[0].settings.style, "arc");
        compare(disk.activeProfile, "A");
    }
    function test_setHidden() {
        const l = W.ownProfiles(secret().profiles);
        compare(W.setHidden(l, "B", true).list[2].hidden, true);
        compare(W.setHidden(l, "S", false).list[1].hidden, undefined);
        // The last visible one stays visible.
        compare(W.setHidden(W.setHidden(l, "B", true).list, "A", true).error, "last");
    }
    function test_removeKeepsOneVisible() {
        const l = W.setHidden(W.ownProfiles(secret().profiles), "B", true).list;
        compare(W.removeProfile(l, "A").error, "last");
        compare(W.removeProfile(l, "B").list.map(p => p.name), ["A", "S"]);
    }

    // ── matugen ──
    function test_matugenArgsImage() {
        compare(W.matugenArgs("image", "/s.png", "light"), ["image", "/s.png", "-m", "light", "--source-color-index", "0"]);
    }
    // Mode palettes are dark only, whatever the scheme.
    // A mode's colour file gets what templates written for `matugen image`
    // read ({{mode}}, {{image}}); without them matugen stops part-way and
    // kitty, yazi and GTK keep the old colours.
    function test_modeColoursAddsImageContext() {
        const out = JSON.parse(W.modeColours('{"colors":{"surface":{"dark":{"color":"#0f1a33"}}}}', "/home/u"));
        compare(out.colors.surface.dark.color, "#0f1a33");
        compare(out.mode, "dark");
        compare(out.image, "/home/u/.cache/current_wallpaper");
    }

    function test_modeColoursKeepsOwnValues() {
        const out = JSON.parse(W.modeColours('{"colors":{},"mode":"light","image":"/x.png"}', "/home/u"));
        compare(out.mode, "light");
        compare(out.image, "/x.png");
    }

    function test_modeColoursBadFile() {
        compare(W.modeColours("not json", "/home/u"), "");
        compare(W.modeColours("[1]", "/home/u"), "");
    }

    function test_matugenArgsJson() {
        compare(W.matugenArgs("json", "/m.json", "light"), ["json", "/m.json", "-m", "dark"]);
    }
}
