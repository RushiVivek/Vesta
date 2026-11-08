# Special workspaces and layout picker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Background-app, minimised and scratchpad special workspaces with keys, a menu, launcher rows and a Settings page; Alt+Tab reaching special workspaces; an Alt+Tab-style layout picker.

**Architecture:** A new installable component `specials` (menu, layout picker, IPC) over a new singleton `services/Specials.qml` (entries, the keep-in-place rule, every action), so the launcher and Settings can use it too. Decisions live in a tested pure lib `services/lib/specials.js`. Alt+Tab's list logic in `services/lib/overview.js` learns about special workspaces.

**Tech Stack:** Quickshell (QML, Qt 6), Hyprland 0.57 Lua dispatch, QtTest via `scripts/test.sh`.

**Spec:** `docs/superpowers/specs/2026-11-08-special-workspaces-design.md`

## Global Constraints

- Hyprland 0.57.1. Dispatches go through `Hypr.dispatch("<Lua>")`. Verified 2026-11-08: a plain dispatcher passes as is (`hl.dsp.workspace.toggle_special("scratchpad")`); anything else must be wrapped: `hl.workspace_rule(...)` fails bare ("expected a dispatcher … or a lua function") and works as `function() hl.workspace_rule({ workspace = "97", layout = "master" }) end`.
- Not yet verified, try with `hyprctl dispatch` in the first task that needs it: `hl.dsp.window.move({ window = "address:0x…", workspace = "special:minimized", follow = false })` (string workspace), and whether `hl.dsp.focus({ window = … })` on a window in a hidden special workspace shows it by itself.
- Vesta never writes the user's Hyprland config. Bind lines go into `~/.config/hypr/binds/system.lua` by hand **with the user's OK** (given for the keys in the spec), and are documented.
- Special workspace names: `special:minimized`, `special:scratchpad`, `special:<entry name>`. Entry names match `^[A-Za-z0-9_-]+$`, are unique, and may not be `minimized` or `scratchpad`.
- Layouts, in this order: `["dwindle", "master", "scrolling", "monocle"]`.
- Keys: SUPER+B menu · SUPER+S scratchpad · SUPER+H minimise/restore · SUPER+Shift+H show minimised · SUPER+Alt+Tab / SUPER+Alt+Shift+Tab layout picker.
- Setting `specialApps`: `[{ name, command, class }]`, always written as a fresh whole list (as `hotCorners`).
- Every new `.qml` in a component folder is listed in that folder's `qmldir` (`tests/qmldir_test.sh`).
- Tests: `scripts/test.sh` (all QtTest files) and `bash tests/qmldir_test.sh`, `bash tests/install_test.sh`. Live checks: `./install.sh --no-deps` then `qs -c vesta kill; qs -c vesta -d` (never `--components X`: it drops everything else).

## Review Focus

1. **App whose class differs in case from the entry** (`Fooyin` vs `fooyin`): matched case-insensitively. → `test_straysCaseInsensitive` (Task 1).
2. **Window the user drags out of a background app's special workspace**: pulled back; but one in `special:minimized` is left there. → `test_straysSkipMinimized` (Task 1), live check (Task 2).
3. **Entries saved with a duplicate, reserved or invalid name, empty command or empty class**: refused in Settings with a message, dropped by `normalizeApps`. → `test_validate*`, `test_normalizeDropsBad` (Task 1).
4. **SUPER+H on an empty workspace / with no focused window**: does nothing, no error. → `test_hideActionNone` (Task 1).
5. **Alt+Tab with only special-workspace windows besides the current one**: the quick tap still goes to the previous regular window when one exists; with none, a special one is picked rather than nothing. → `test_switcherSpecialsLast`, `test_switcherOnlySpecials` (Task 5).

---

### Task 1: Decisions lib `services/lib/specials.js`

**Files:**
- Create: `services/lib/specials.js` (`.pragma library`)
- Test: `tests/tst_specials.qml`

**Interfaces:**
- Produces (all pure; `windows` are `Windows.list`-shaped `{ address, appClass, workspace (id), workspaceName }`):
  - `RESERVED = ["minimized", "scratchpad"]`, `LAYOUTS = ["dwindle", "master", "scrolling", "monocle"]`
  - `validateApp(app, others) -> string` — `""` if fine, else a short message: `"Name can only use letters, digits, - and _"`, `"Name already used"`, `"Name is reserved"`, `"Command is empty"`, `"Window class is empty"`. `others` = the other entries.
  - `normalizeApps(raw) -> [{ name, command, class }]` — non-array → `[]`; fields coerced to trimmed strings; invalid or later-duplicate entries dropped.
  - `specialOf(workspaceName) -> string` — `"special:foo"` → `"foo"`, else `""`.
  - `appFor(window, apps) -> object|null` — entry whose `class` equals `window.appClass` case-insensitively.
  - `strays(windows, apps) -> [{ address, name }]` — matching windows not already in their own special workspace and **not** in `special:minimized`.
  - `hideAction(window, regularId) -> { kind: "minimise" } | { kind: "restore", workspace: int } | null` — `null` when `window` is null/has no address; `restore` (to `regularId`) when it's in `special:minimized`; else `minimise`.
  - `pickPlan(app, windows, shownSpecial) -> { start: bool, fetch: string, toggle: bool }` — `shownSpecial` = special name shown on the focused monitor (`""` if none). No matching window → `{ start: true, fetch: "", toggle: shownSpecial !== app.name }`. Window elsewhere than `special:<name>` → `fetch` its address, `toggle: shownSpecial !== app.name`. Already there → `fetch: ""`, `toggle: true` (shows it, or hides it when it's the one shown).
  - `layoutIndex(current, step) -> int` — the index after stepping from `current` in `LAYOUTS` (unknown current counts as index 0 before stepping).
  - `layoutRuleTarget(workspaceName, isSpecial) -> string` — special → the name as is (`"special:scratchpad"`); regular → `"name:" + workspaceName`.

- [ ] **Step 1: Write the failing tests** in `tests/tst_specials.qml` (`import "../services/lib/specials.js" as S`, `TestCase { name: "Specials" }`):

```js
const fooyin = { name: "music", command: "fooyin", class: "fooyin" };
const koto = { name: "koto", command: "koto serve", class: "koto" };
function w(address, appClass, workspace, workspaceName) {
    return { address: address, appClass: appClass, workspace: workspace, workspaceName: workspaceName };
}
function test_validateOk() { compare(S.validateApp(fooyin, [koto]), ""); }
function test_validateName() {
    compare(S.validateApp({ name: "my app", command: "x", class: "x" }, []), "Name can only use letters, digits, - and _");
    compare(S.validateApp({ name: "", command: "x", class: "x" }, []), "Name can only use letters, digits, - and _");
    compare(S.validateApp({ name: "koto", command: "x", class: "y" }, [koto]), "Name already used");
    compare(S.validateApp({ name: "scratchpad", command: "x", class: "y" }, []), "Name is reserved");
}
function test_validateFields() {
    compare(S.validateApp({ name: "a", command: " ", class: "x" }, []), "Command is empty");
    compare(S.validateApp({ name: "a", command: "x", class: "" }, []), "Window class is empty");
}
function test_normalizeDropsBad() {
    compare(S.normalizeApps("x"), []);
    const out = S.normalizeApps([fooyin, { name: "music", command: "y", class: "y" }, { name: "bad name", command: "z", class: "z" }, { name: " koto ", command: "koto serve", class: 5 }]);
    compare(out.map(a => a.name), ["music", "koto"]);
    compare(out[1].class, "5");
}
function test_specialOf() { compare(S.specialOf("special:music"), "music"); compare(S.specialOf("3"), ""); }
function test_straysCaseInsensitive() {
    compare(S.strays([w("0x1", "Fooyin", 3, "3")], [fooyin]), [{ address: "0x1", name: "music" }]);
}
function test_straysSkipHome() { compare(S.strays([w("0x1", "fooyin", -98, "special:music")], [fooyin]), []); }
function test_straysSkipMinimized() { compare(S.strays([w("0x1", "fooyin", -97, "special:minimized")], [fooyin]), []); }
function test_straysFromOtherSpecial() {
    compare(S.strays([w("0x1", "fooyin", -96, "special:scratchpad")], [fooyin]), [{ address: "0x1", name: "music" }]);
}
function test_hideActionNone() { compare(S.hideAction(null, 3), null); compare(S.hideAction({ address: "" }, 3), null); }
function test_hideAction() {
    compare(S.hideAction(w("0x1", "kitty", 3, "3"), 3), { kind: "minimise" });
    compare(S.hideAction(w("0x1", "kitty", -96, "special:scratchpad"), 3), { kind: "minimise" });
    compare(S.hideAction(w("0x1", "kitty", -97, "special:minimized"), 4), { kind: "restore", workspace: 4 });
}
function test_pickPlanStart() { compare(S.pickPlan(fooyin, [], ""), { start: true, fetch: "", toggle: true }); }
function test_pickPlanFetchMinimized() {
    compare(S.pickPlan(fooyin, [w("0x1", "fooyin", -97, "special:minimized")], ""), { start: false, fetch: "0x1", toggle: true });
}
function test_pickPlanShowHide() {
    const ws = [w("0x1", "fooyin", -98, "special:music")];
    compare(S.pickPlan(fooyin, ws, ""), { start: false, fetch: "", toggle: true });
    compare(S.pickPlan(fooyin, ws, "music"), { start: false, fetch: "", toggle: true });
    compare(S.pickPlan(fooyin, [w("0x1", "fooyin", -97, "special:minimized")], "music"), { start: false, fetch: "0x1", toggle: false });
}
function test_layoutIndex() {
    compare(S.layoutIndex("dwindle", 1), 1);
    compare(S.layoutIndex("monocle", 1), 0);
    compare(S.layoutIndex("dwindle", -1), 3);
    compare(S.layoutIndex("weird", 1), 1);
}
function test_layoutRuleTarget() {
    compare(S.layoutRuleTarget("special:scratchpad", true), "special:scratchpad");
    compare(S.layoutRuleTarget("3", false), "name:3");
}
```

- [ ] **Step 2: Run** `scripts/test.sh 2>&1 | grep -E "Specials|Totals"` — expect failures (file missing).
- [ ] **Step 3: Implement** `services/lib/specials.js` to the Interfaces above.
- [ ] **Step 4: Run** `scripts/test.sh 2>&1 | grep -E "FAIL|Totals"` — expect 0 failures.
- [ ] **Step 5: Commit** `feat(specials): decisions lib for special workspaces and layouts`.

---

### Task 2: Service, component skeleton, minimise and scratchpad

**Files:**
- Modify: `core/lib/registry.js` (append `"specials"` to `ALL_COMPONENTS`), `tests/tst_registry.qml` (`test_hasSpecials`), `tests/install_test.sh:43` (add `specials` to the loop)
- Modify: `core/Settings.qml` (alias `specialApps` + adapter `property var specialApps: []`)
- Modify: `services/Windows.qml` (each `list` entry gains `workspaceName: t.workspace?.name ?? o.workspace?.name ?? ""`)
- Create: `services/Specials.qml` (singleton)
- Create: `components/specials/Main.qml`, `components/specials/qmldir`, `components/specials/deps` (`quickshell`)
- Create: `docs/components/specials.md`; Modify: `docs/ipc.md`, `README.md` (component list in the `--components` line and the settings list)
- Modify (user's OK given): `~/.config/hypr/binds/system.lua`

**Interfaces:**
- Consumes: Task 1 lib.
- Produces — `Specials` singleton:
  - `readonly property var apps` = `S.normalizeApps(Settings.specialApps)`
  - `property bool keeping: false` — the component sets it `true`; only then are strays moved.
  - `function shownOn(monitor: string): string` — special name shown on that monitor (from `Hyprland.monitors…lastIpcObject.specialWorkspace.name` via `S.specialOf`), `""` if none.
  - `function toggle(name: string)` — `toggle_special(name)` on the focused monitor.
  - `function moveTo(address: string, workspace: string)` — `hl.dsp.window.move({ window = "address:…", workspace = <workspace>, follow = false })`; `workspace` is `"special:x"` or a number as string.
  - `function hideOrRestore()` — `S.hideAction` on the focused window; restore = move to the regular id, then hide `special:minimized` if shown.
  - `function pick(name: string)` — runs `S.pickPlan`: `start` → `Quickshell.execDetached(["sh", "-c", command])`; `fetch` → `moveTo(addr, "special:" + name)`; `toggle` → `toggle(name)`.
  - Keep rule: on `Windows.list` change while `keeping`, `S.strays(Windows.list, apps)` → `moveTo(address, "special:" + name)` each, once per address per change (no repeat while a move is in flight). Runs at start (first list) and when `apps` changes, which covers the spec's "sweep at start and on save".
- Produces — IPC target `specials` in `Main.qml`: `scratchpad()`, `minimise()`, `minimized()` (the menu and layout functions come in Tasks 3 and 6).

- [ ] **Step 1: Registry test** `test_hasSpecials` (`compare(R.ALL_COMPONENTS.indexOf("specials") !== -1, true)`); run, see it fail; add `"specials"` to `ALL_COMPONENTS`; add `specials` to `install_test.sh`'s loop; `scripts/test.sh` and `bash tests/install_test.sh` pass.
- [ ] **Step 2: Try the unverified dispatch** on a throwaway window: `kitty --class vesta-test &`, then `hyprctl dispatch 'hl.dsp.window.move({ window = "class:vesta-test", workspace = "special:minimized", follow = false })'` → it vanishes from the workspace; `hyprctl clients -j | jq '.[]|select(.class=="vesta-test").workspace.name'` → `"special:minimized"`. If the string form is refused, find the form that works on the Hyprland wiki (`/hyprwm/hyprland-wiki` on Context7) and use it in `moveTo`. Close the test window by its address only (see `kill-test-safety`: never send keys to whatever is focused).
- [ ] **Step 3: Implement** Settings key, `Windows.workspaceName`, `services/Specials.qml`, and `components/specials/Main.qml` (sets `Specials.keeping = true`, IPC handler). `qmldir` may be empty of types for now; keep `bash tests/qmldir_test.sh` passing.
- [ ] **Step 4: Binds** in `~/.config/hypr/binds/system.lua`:

```lua
-- Special workspaces (Vesta)
hl.bind("SUPER + S", hl.dsp.exec_cmd("qs -c vesta ipc call specials scratchpad"))
hl.bind("SUPER + H", hl.dsp.exec_cmd("qs -c vesta ipc call specials minimise"))
hl.bind("SUPER + SHIFT + H", hl.dsp.exec_cmd("qs -c vesta ipc call specials minimized"))
```

`hyprctl reload`; `hyprctl configerrors` empty.
- [ ] **Step 5: Live check** (install, restart as in Global Constraints): SUPER+S on an empty scratchpad shows it (dimmed; blur only once the user sets `decoration:blur:special`); a terminal opened there stays after hide/show. SUPER+H on the test window hides it; SUPER+Shift+H shows minimised; SUPER+H on it there puts it on the workspace you were on and minimised closes. SUPER+H on an empty workspace: nothing, no warning in `qs -c vesta log`. Add a temporary entry by hand in `~/.config/vesta/settings.json` (`specialApps: [{ "name": "test", "command": "kitty --class vesta-test", "class": "vesta-test" }]`): a new `vesta-test` window lands in `special:test`; drag it to a regular workspace → pulled back; minimise it → it stays minimised. Remove the entry afterwards.
- [ ] **Step 6: Docs**: `docs/components/specials.md` (what each key does, the three bind lines, the blur line `decoration = { blur = { special = true } }` as the user's own config choice, the `specialApps` format); `docs/ipc.md` section for target `specials`; README component lists.
- [ ] **Step 7: Commit** (review the staged diff first) `feat(specials): minimise and scratchpad special workspaces, background apps kept in place`.

---

### Task 3: Background-apps menu (SUPER+B) and launcher rows

**Files:**
- Create: `components/specials/AppMenu.qml`; Modify: `components/specials/qmldir`, `components/specials/Main.qml` (IPC `menu()`)
- Modify: `components/launcher/Catalog.qml` (rows), `tests/tst_launcher.qml` only if it pins the row list
- Modify: `~/.config/hypr/binds/system.lua`, `docs/components/specials.md`, `docs/components/launcher.md`, `docs/ipc.md`

**Interfaces:**
- Consumes: `Specials.apps`, `Specials.pick(name)`, `Specials.shownOn(monitor)`, `Windows.list`, `S.appFor`.
- Produces: IPC `specials menu()` (toggles the menu).

- [ ] **Step 1: Implement `AppMenu.qml`**: a `PanelWindow` on the focused monitor, overlay layer, namespace `vesta-specials-menu`, `ModeSurface { kind: "panel" }`, keyboard Exclusive while open, sized and styled like the Alt+Tab popup's card. One row per `Specials.apps` entry: number (1–9), app icon (`DesktopEntries.heuristicLookup(class)`, as `SwitcherItem`), name, and a dot when a window of that class exists. Up/Down move, Enter or click picks, 1–9 pick directly, Esc or click outside closes. Picking closes the menu first, then calls `Specials.pick(name)` once the keyboard is let go (same 60 ms pattern as `AltTabControl.closeThen`). With no entries: one line "No background apps — add them in Settings" that opens `SettingsPanel.show("specials")` on Enter/click.
- [ ] **Step 2: Launcher rows** in `Catalog.commands`: when `has("specials")`, for each `Specials.apps` entry `row("cmd:special-" + name, "Background app", "Show " + name, <same code point as the Settings page>, () => Specials.pick(name))`.
- [ ] **Step 3: Bind** `hl.bind("SUPER + B", hl.dsp.exec_cmd("qs -c vesta ipc call specials menu"))`; reload, no config errors.
- [ ] **Step 4: Live check** with the temporary `test` entry: SUPER+B lists it without a dot; Enter starts it and shows `special:test`; SUPER+B, 1 hides it; minimise it, then SUPER+B, 1 → it's back in `special:test` and shown; spotlight "show test" does the same. `scripts/test.sh` passes.
- [ ] **Step 5: Docs** and **commit** `feat(specials): background-apps menu and launcher rows`.

---

### Task 4: Settings page "Special workspaces"

**Files:**
- Create: `components/settings/SpecialsPage.qml`; Modify: `components/settings/qmldir`
- Modify: `services/lib/settingspages.js` (add `{ id: "specials", name: "Special workspaces", icon: <a fitting MDI code point>, file: "SpecialsPage.qml", needs: ["specials"] }` after `overview`), `tests/tst_settingspages.qml` (`test_specialsPageNeedsSpecials`)
- Modify: `docs/components/settings.md`, `docs/ipc.md` (`settings open` page list)

**Interfaces:**
- Consumes: `S.validateApp`, `S.normalizeApps`, `Settings.specialApps`, `Windows.list` (for "use an open window"), existing `Section`, `TextRow`.

- [ ] **Step 1: Test** `test_specialsPageNeedsSpecials`: `verify(ids(P.shown(["specials"])).includes("specials")); verify(!ids(P.shown([])).includes("specials"));` — run, fails; add the page entry; passes.
- [ ] **Step 2: Implement `SpecialsPage.qml`**: section "Background apps"; per entry a block of three `TextRow`s (Name, Command, Window class) and a Remove button; an "Add app" button appending a blank draft. Edits go to a page-local draft list; a draft entry is written to `Settings.specialApps` (fresh array of all valid entries) only when `S.validateApp(entry, others)` is `""`; otherwise its message shows under the block in `Theme.subtext`/error colour and the saved list keeps the old value (same idea as the hot-corner arg held on the page). Window class row offers a small menu of classes from `Windows.list` (unique, sorted) to fill it.
- [ ] **Step 3: Live check**: add "test" (`kitty --class vesta-test`, class picked from the list) → saved to `settings.json`, SUPER+B lists it; rename to "my app" → message "Name can only use letters, digits, - and _", file unchanged; remove → gone from file and menu. `scripts/test.sh` passes; `bash tests/qmldir_test.sh` ok.
- [ ] **Step 4: Docs** and **commit** `feat(settings): special workspaces page`.

---

### Task 5: Alt+Tab reaches special workspaces

**Files:**
- Modify: `services/lib/overview.js` (`switcherList`), `tests/tst_overview.qml`
- Modify: `components/overview/AltTabControl.qml` (pass the shown special; release shows the special first), `components/overview/SwitcherItem.qml` (badge)
- Modify: `docs/components/overview.md` (the "Windows in special workspaces are left out" lines for Alt+Tab)

**Interfaces:**
- Changes: `switcherList(order, windows, monitor, workspace, scope, shownSpecial)` — `shownSpecial` is the id (negative) of the special workspace shown on `monitor`, `0` if none. Scope `"workspace"`: unchanged (regular `workspace` only). Scope `"all"`: regular windows on `monitor`, plus windows of **every** special workspace on any monitor. Order: by `order` rank as today, but special windows not in `shownSpecial` come after all others (stable, MRU among themselves).
- Consumes: `Windows.list[].workspaceName`, `Specials`-free (overview must work without the `specials` component: read the shown special straight from `Hyprland.monitors…lastIpcObject.specialWorkspace`).

- [ ] **Step 1: Failing tests** in `tst_overview.qml` (window helper `{ address, monitor, workspace }`):

```js
function test_switcherSpecialsLast() {
    const ws = [{ address: "a", monitor: "M", workspace: 1 }, { address: "s", monitor: "M", workspace: -98 }, { address: "b", monitor: "M", workspace: 2 }];
    compare(O.switcherList(["a", "s", "b"], ws, "M", 1, "all", 0), ["a", "b", "s"]);
}
function test_switcherShownSpecialInOrder() {
    const ws = [{ address: "a", monitor: "M", workspace: 1 }, { address: "s", monitor: "M", workspace: -98 }, { address: "b", monitor: "M", workspace: 2 }];
    compare(O.switcherList(["a", "s", "b"], ws, "M", 1, "all", -98), ["a", "s", "b"]);
}
function test_switcherSpecialsFromOtherMonitor() {
    const ws = [{ address: "a", monitor: "M", workspace: 1 }, { address: "s", monitor: "N", workspace: -97 }, { address: "x", monitor: "N", workspace: 5 }];
    compare(O.switcherList([], ws, "M", 1, "all", 0), ["a", "s"]);
}
function test_switcherWorkspaceScopeNoSpecials() {
    const ws = [{ address: "a", monitor: "M", workspace: 1 }, { address: "s", monitor: "M", workspace: -98 }];
    compare(O.switcherList([], ws, "M", 1, "workspace", -98), ["a"]);
}
function test_switcherOnlySpecials() {
    const ws = [{ address: "a", monitor: "M", workspace: 1 }, { address: "s", monitor: "M", workspace: -98 }];
    compare(O.firstPick(O.switcherList(["a", "s"], ws, "M", 1, "all", 0)), 1);
}
```

Update the existing `test_switcherListMru` expectation (it asserts specials are left out) to the new rule.
- [ ] **Step 2: Run**, see the new tests fail; **implement** `switcherList`; run, all pass.
- [ ] **Step 3: `AltTabControl`**: pass the focused monitor's shown special id to both `switcherList` calls. In `release()`, for a picked window with `workspace < 0` whose special isn't shown on `monitorName`: the after-close action first dispatches `hl.dsp.workspace.toggle_special("<name>")` (name from `workspaceName`, without `special:`), then `Windows.focus(address)`. First check with `hyprctl dispatch` whether focusing alone already shows it; if it does, skip the toggle (a toggle would then hide it).
- [ ] **Step 4: Badge** in `SwitcherItem`: when `window.workspace < 0`, a small pill over the picture's top-left corner with the special name (`minimized`, `scratchpad`, entry name), `Theme.surface`/`Theme.subtext`, 11 px.
- [ ] **Step 5: Live check**: minimise a window, Alt+Tab → it's at the end with a "minimized" badge; pick it → minimised shows with it focused, on the monitor you're on even if minimised was last shown elsewhere (try with a second monitor if one is connected); quick-tap Alt+Tab right after hiding the scratchpad → goes to the previous regular window. Focus and grid views still show no special windows.
- [ ] **Step 6: Docs** and **commit** `feat(overview): Alt+Tab lists windows in special workspaces`.

---

### Task 6: Layout picker (SUPER+Alt+Tab)

**Files:**
- Create: `components/specials/LayoutControl.qml` (state, keys, apply), `components/specials/LayoutPicker.qml` (window and drawing); Modify: `components/specials/qmldir`, `components/specials/Main.qml` (IPC `layouts()`, `layoutsBack()`)
- Modify: `~/.config/hypr/binds/system.lua`, `docs/components/specials.md`, `docs/ipc.md`

**Interfaces:**
- Consumes: `S.LAYOUTS`, `S.layoutIndex`, `S.layoutRuleTarget`, `Hypr.dispatch`.
- `LayoutControl`: `property bool open`, `property int index`, `property string monitorName`, `property string target` (the rule target taken on opening), `next()`, `back()`, `release()`, `cancel()`, `key(event)`, `keyReleased(event)`.

- [ ] **Step 1: Implement**, mirroring `AltTabControl`/`AltTab` (read both first): IPC `layouts()` → `next()`, which opens when closed (index = `S.layoutIndex(current, 1)`) or steps; `layoutsBack()` → `back()` (from closed: `S.layoutIndex(current, -1)`). Current layout and target: if the focused monitor shows a special workspace, that workspace (`lastIpcObject.specialWorkspace.name`, its `tiledLayout` from `Hyprland.workspaces` / `hyprctl workspaces -j`), else the active workspace's `tiledLayout` and name. Window maps at once invisible to take the keyboard; the strip draws after 150 ms if still held (same as Alt+Tab, so a quick tap applies the next layout without anything showing). Keys while open: Tab next, Backtab back, Esc cancel; releasing `Qt.Key_Super_L`/`Key_Super_R`/`Key_Meta` or `Qt.Key_Alt` → `release()`; a key press with neither `Qt.MetaModifier` nor `Qt.AltModifier` held → `release()` (missed release), Esc → `cancel()`. `release()` closes, then after the keyboard is let go dispatches `function() hl.workspace_rule({ workspace = "<target>", layout = "<LAYOUTS[index]>" }) end`. The strip: four names in a row, centred on `monitorName`, current pick highlighted like `SwitcherItem`'s selection.
- [ ] **Step 2: Binds**:

```lua
hl.bind("SUPER + ALT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call specials layouts"))
hl.bind("SUPER + ALT + SHIFT + TAB", hl.dsp.exec_cmd("qs -c vesta ipc call specials layoutsBack"))
```

reload, no config errors.
- [ ] **Step 3: Live check** on a workspace with 3 windows: quick tap → next layout (`hyprctl activeworkspace -j | jq .tiledLayout`); hold, Tab ×2, release → two steps on; hold, Esc → unchanged; open the scratchpad with two terminals and pick master → only the scratchpad changes. Put the workspace back to `dwindle` after. `scripts/test.sh`, `bash tests/qmldir_test.sh` pass.
- [ ] **Step 4: Docs** and **commit** `feat(specials): SUPER+Alt+Tab layout picker`.
