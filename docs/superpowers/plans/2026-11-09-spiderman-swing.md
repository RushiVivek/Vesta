# Spider-Man swing (round 3) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** In Spider-Man mode a keyboard workspace switch fires the approved web swing (arm, braided web, cone on the seam, reel, let go at halfway), and switches Vesta didn't start show an "already stuck" web; Normal is unchanged.

**Architecture:** A mode-neutral seam: `ModeDef.workspaceSwitch = { overlay, curve, ms }`. While a mode sets it, `Hypr` adds Lua that sets Hyprland's workspace slide to the same curve and runs `core/lead.lua`, which reads the user's own Hyprland config in a sandbox (Hyprland's dispatchers are opaque, so `hyprctl binds` can't say where a bind goes) and reroutes the workspace binds it finds through `qs ipc call workspace go <kind> <target>`. `core/WorkspaceLead` decides lead / dispatch-now / follow; `core/SwitchStage` hosts the mode's overlay on each screen. Spider-Man's overlay is the spike, rebuilt in three small files.

**Tech Stack:** QML (Qt 6, Quickshell), Canvas, Lua 5.5 (inside Hyprland 0.57.1, and `lua5.5` for tests), rsvg-convert, qmltestrunner, bash.

**Spec:** `docs/superpowers/specs/2026-11-09-spider-man-mode-design.md` ("Workspace switch", "Constraints"). Code reference: `spikes/swing/` (untracked; read, don't copy wholesale).

## Global Constraints

- Slide curve `[0.5, 0, 0.3, 1.12]` over `500` ms, for Hyprland and the overlay alike; about 300 ms from key to movement (the windup).
- Vesta shoots first, then dispatches exactly what the user's bind did. Unbind before rebind (otherwise both fire).
- The shell never edits `~/.config/hypr`; leaving the mode reloads Hyprland, which restores the user's binds.
- Move-and-follow binds (`hl.dsp.window.move({ workspace })` without `follow = false`) count as switches; send-away binds don't.
- Only the switching monitor shows the arm and web.
- Reduce motion: no arm, no web; keys dispatch at once. Durations divide by `Settings.motionSpeed` (clamped 0.5–2), Hyprland's slide too.
- Input never waits on animation beyond the approved windup; a repeat during a windup is never lost or reordered.
- Webs are ink: a white braided strand with a black outline. Art that moves is drawn in code or pre-rendered with `rsvg-convert`; the hand is a placeholder, swappable in one file.
- No `if (mode === …)` in core or components; Normal sets `workspaceSwitch: null`.
- Test command: `scripts/test.sh` (QML tests + `tests/*_test.sh`). Python via `uv run`. Install with `./install.sh --no-deps`; one `qs -c vesta` (kill the older PID); live input tests follow the project memory's safety rules.

## Review Focus

1. **Mashing or holding a switch key** (SUPER+U ×3 fast): three switches, in order, none dropped; only the first gets the windup. → Task 3 `test_repeatDuringWindupFlushes`.
2. **Focusing another monitor** (SUPER+CTRL+arrow, a click), or SUPER+N for a workspace shown on the other monitor: no arm, no web anywhere. → Task 1 `test_targetOnOtherMonitor` and `test_followDir`, Task 3 Step 6 / Task 4 Step 6 live checks.
3. **Vesta not running** (crash, restart) while the rerouted binds are in Hyprland: the keys still switch. → Task 2 `fallback` case (`|| hyprctl dispatch …`).
4. **A workspace named with spaces or quotes** (`"it's mine"`): reaches Hyprland unchanged, no shell injection. → Task 1 `test_dispatchLuaEscapes`, Task 2 `quoted name` case.
5. **A user config that errors or loops** when read in the sandbox: Hyprland never hangs, binds read before the error are still rerouted, nothing else is touched. → Task 2 `error` and `loop` cases.

---

### Task 1: Pure lead logic (`core/lib/lead.js`)

**Files:**
- Create: `core/lib/lead.js` (`.pragma library`)
- Test: `tests/tst_lead.qml`

**Interfaces:**
- Produces:
  - `dispatchLua(kind: string, target: string): string`: `"focus"` → `hl.dsp.focus({ workspace = "<t>" })`, `"move"` → `hl.dsp.window.move({ workspace = "<t>" })`; `\` and `"` in `t` backslash-escaped; any other kind → `""`.
  - `targetId(target: string, here: int, ids: int[], elsewhere: int[]): int|null`. `ids`: regular workspace ids on the focused monitor, sorted; `elsewhere`: ids shown or living on other monitors. `"N"` → N, or null if N is in `elsewhere`; `"+N"`, `"-N"`, `"r+N"`, `"r-N"` → `max(1, here ± N)`; `"e±N"`, `"m±N"` → N steps through `ids` from `here`, wrapping; anything else (names, `previous`, `special:…`, `empty`) → null.
  - `direction(from: int, to: int|null): int` → -1, 0 or 1 (0 for null or equal).
  - `followDir(lastActive: object, monitor: string, id: int): int`: 0 when `id <= 0`, the monitor is unknown, or `lastActive[monitor] === id`; else sign of `id - lastActive[monitor]`.
  - `leadLua(o: { curve: real[4], ms: int, speed: real, script: string, call: string }): string`, three lines: `hl.curve("vesta_switch", { type = "bezier", points = { {x1, y1}, {x2, y2} } })`, `hl.animation({ leaf = "workspaces", enabled = true, speed = S, bezier = "vesta_switch", style = "slide" })` with `S = ms / clamp(speed, 0.5, 2) / 100` rounded to 2 places, then `VESTA_LEAD = { call = "<call>" }` and `dofile("<script>")` on one line each (strings escaped as above). Never starts with `--`.

- [ ] **Step 1: Write the failing tests** in `tests/tst_lead.qml` (import `"../core/lib/lead.js" as L`):
  - `test_dispatchLua`: `L.dispatchLua("focus", "3") === 'hl.dsp.focus({ workspace = "3" })'`; `"move","e+1"` → `'hl.dsp.window.move({ workspace = "e+1" })'`; `"rm","3"` → `""`.
  - `test_dispatchLuaEscapes`: target `it's "x"\` → `workspace = "it's \"x\"\\"`.
  - `test_targetNumbers`: `targetId("4", 2, [1,2,4], [])` → 4; `("+1", 2, …)` → 3; `("r-5", 2, …)` → 1.
  - `test_targetExisting`: `("e+1", 2, [1,2,4], [])` → 4; `("e+1", 4, [1,2,4], [])` → 1 (wraps); `("e-1", 1, [1,2,4], [])` → 4; `("m+2", 1, [1,2,4], [])` → 4.
  - `test_targetOnOtherMonitor`: `("7", 2, [1,2], [7])` → null.
  - `test_targetUnknown`: `"previous"`, `"special:magic"`, `"name:web"`, `""` → null.
  - `test_direction`: `(2,4)` → 1, `(4,1)` → -1, `(3,3)` → 0, `(3,null)` → 0.
  - `test_followDir`: `({DP-1: 2}, "DP-1", 5)` → 1; same id → 0; `"HDMI-A-1"` unknown → 0; id `-98` → 0.
  - `test_leadLua`: with `{ curve: [0.5,0,0.3,1.12], ms: 500, speed: 1, script: "/s/core/lead.lua", call: "qs -p '/s' ipc call workspace go" }` the text contains `points = { {0.5, 0}, {0.3, 1.12} }`, `speed = 5,` and `dofile("/s/core/lead.lua")`; with `speed: 2` → `speed = 2.5,`; with `speed: 9` → `speed = 2.5,` (clamped); `!text.startsWith("--")`.
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: `tst_lead` fails (lead.js missing).
- [ ] **Step 3: Implement** the Interfaces above in `core/lib/lead.js`, with a comment on each function saying why (e.g. why `elsewhere` exists: focusing a workspace on another monitor moves focus, not a slide).
- [ ] **Step 4: Run** `scripts/test.sh`. Expected: all pass.
- [ ] **Step 5: Commit** `feat(lead): pure rules for leading workspace switches`.

### Task 2: Reroute the user's workspace binds (`core/lead.lua`)

**Files:**
- Create: `core/lead.lua`, `tests/lead_lua_test.sh`, `tests/lead_fixture/` (a fake Hyprland config: `hyprland.lua` + `binds/init.lua`)

**Interfaces:**
- Consumes: global `VESTA_LEAD = { call }` (Task 1 `leadLua`), global `hl` (Hyprland's real API), `package.path` (Hyprland puts the config dir first: `<dir>/?.lua;…`).
- Produces: for every **top-level keyboard** bind whose dispatcher is `focus{ workspace }` (only that key) or `window.move{ workspace }` with `follow ~= false` and no `window`, and whose workspace isn't `special:…`, the key is unbound and rebound to `hl.dsp.exec_cmd(<call> .. " " .. kind .. " " .. shq(ws) .. " || hyprctl dispatch " .. shq(dispatchLua))` with the bind's own options table. `kind` is `focus` / `move`; `shq` single-quotes for `sh`. Other binds on the same key are bound again with the real dispatcher (`hl.dsp` path + the same args + options). A key is left completely alone if any bind on it is a Lua function, mouse (`mouse` in the key or `opts.mouse`), inside a submap, or has args that aren't plain strings / numbers / booleans.

How it reads the config (the part a signature doesn't fix):
- Config dir = the first `package.path` entry with `/?.lua` stripped; entry file `<dir>/hyprland.lua`.
- Load it with `loadfile(path, "t", env)`. `env` has only `string table math pairs ipairs next select type tostring tonumber pcall error assert unpack print(no-op)`, `os = { getenv, time, date, clock }`, its own `require` (resolves `a.b` to `<dir>/a/b.lua` then `<dir>/a/b/init.lua`, same `env`, cached), and a stub `hl`: `hl.bind`/`hl.unbind` record (an unbind drops earlier records for that key); `hl.dsp.<path>(args)` returns `{ path = "window.move", args = args }`; `hl.define_submap(name, fn)` calls any function argument with a "submap" flag set, so those binds are recorded as submap binds; every other `hl.*` is a no-op returning nil.
- Keys group by a normal form: split on `+`, trim, upper-case, mods sorted, key last.
- `debug.sethook` stops the load after 5,000,000 instructions; the hook is always cleared. The load runs under `pcall`; on an error or timeout, whatever was recorded before it is still used, and a one-line warning goes to Hyprland's log via `print`.
- The plan (what to unbind and bind) is built in full before the first real `hl.unbind`; each key's unbind+rebind runs in its own `pcall`.

- [ ] **Step 1: Write the fixture** `tests/lead_fixture/`: `hyprland.lua` does `require("binds")`; `binds/init.lua` holds one bind per case below, plus `hl.config({...})`, `hl.gesture({...})` and `local m = hl.get_active_monitor()` to prove stubs are harmless.
- [ ] **Step 2: Write the failing test** `tests/lead_lua_test.sh`: runs `lua5.5` with a fake real `hl` that prints `unbind <keys>` / `bind <keys> <path> <args as k=v> <opts>` / `bind <keys> exec <cmd>`, `package.path="<fixture>/?.lua;<fixture>/?/init.lua"`, `VESTA_LEAD={call="CALL"}`, then `dofile core/lead.lua`; asserts with `grep -F` (and `! grep`):
  - `SUPER + 1` focus `"1"` → `unbind SUPER + 1` and `bind SUPER + 1 exec CALL focus '1' || hyprctl dispatch 'hl.dsp.focus({ workspace = "1" })'` (**fallback** case).
  - `SUPER + U` focus `"e+1"` with `{ repeating = true }` → exec bind carrying `repeating=true`.
  - `SUPER + SHIFT + 1` `window.move{ workspace = 1 }` (a number) → `CALL move '1'`.
  - `window.move{ workspace = "2", follow = false }` → not touched.
  - `window.move{ workspace = "special:magic" }` → not touched.
  - `SUPER + mouse_down` focus `"e+1"` → not touched.
  - a Lua-function bind on `SUPER + F1`, and a workspace bind sharing `SUPER + F2` with a function bind → neither touched.
  - `SUPER + CTRL + down` with `focus{ monitor = "d" }` then `window.move{ workspace = "e+1" }` → one `unbind`, a re-bind `focus monitor=d`, and the exec bind.
  - **quoted name**: focus `"it's mine"` → `CALL focus 'it'\''s mine'`.
  - a workspace bind made inside `hl.define_submap("resize", function() … end)` → not touched.
  - **error**: a second fixture `tests/lead_fixture_error/` whose binds file binds `SUPER + 1` then calls `nil_function()` → `SUPER + 1` still rerouted; script exits 0.
  - **loop**: a third fixture `tests/lead_fixture_loop/` with `SUPER + 1` then `while true do end` → returns within 10 s (`timeout 10`), `SUPER + 1` rerouted.
- [ ] **Step 3: Run** `bash tests/lead_lua_test.sh`. Expected: FAIL (`core/lead.lua` missing).
- [ ] **Step 4: Implement** `core/lead.lua` per the Interfaces and the reading rules above, with a header comment on why the config is read in a sandbox (dispatchers are opaque userdata; `hyprctl binds` shows only `HL.Dispatcher(focus)`).
- [ ] **Step 5: Run** `bash tests/lead_lua_test.sh`. Expected: `lead_lua: ok`.
- [ ] **Step 6: Check against the real Hyprland, read-only:** write a scratchpad script that sets `VESTA_LEAD = { call = "echo" }`, replaces `hl.bind`/`hl.unbind` with recorders writing to a scratchpad file, and `dofile`s `core/lead.lua` via `hyprctl eval "dofile('<scratch>/dry.lua')"`. Expected: the file lists the user's SUPER+1–9, SUPER+U/I, SUPER+Page_Up/Down, SUPER+SHIFT+1–8/U/I/Page_Up/Down, SUPER+CTRL+U/I/up/down; not the mouse-wheel binds. Then `hyprctl reload` to drop the recorders.
- [ ] **Step 7: Commit** `feat(lead): reroute the user's workspace binds through the shell`.

### Task 3: The seam: `workspaceSwitch`, `Hypr`, `WorkspaceLead`, `SwitchStage`

**Files:**
- Modify: `core/ModeDef.qml`, `core/Hypr.qml` (`luaOf`, motion-speed re-apply), `core/Ipc.qml`, `shell.qml`, `modes/normal/ModePack.qml`, `docs/core.md`
- Create: `core/SwitchOverlay.qml`, `core/WorkspaceLead.qml`, `core/SwitchStage.qml`
- Test: `tests/tst_lead.qml` (decision helper), `tests/tst_modes.qml`

**Interfaces:**
- Consumes: Task 1 (`L.*`), Task 2 (`core/lead.lua`).
- Produces:
  - `ModeDef.workspaceSwitch: var` = `{ overlay: Component, curve: real[4], ms: int }`; `undefined` falls back to Normal's `null` (no lead, Hyprland untouched).
  - `Hypr.luaOf(mode)` appends `L.leadLua({ curve, ms, speed: Settings.motionSpeed, script: Paths.shellDir + "/core/lead.lua", call: "qs -p '" + Paths.shellDir + "' ipc call workspace go" })` when that mode's own def has `workspaceSwitch`. On `Settings.motionSpeedChanged`, if the current def has one: `apply(M.hyprActions(lastApplied.text(), luaOf(Mode.current), "switch"))` (a reload, then the new speed).
  - `SwitchOverlay` (base, `Item`): in `dir: int`, `speed: real` (clamped motionSpeed), `curve: var`, `ms: int`; out `busy: bool`; `signal fired()`; `function lead(dir: int)`, `function follow(dir: int)`. Contract (doc comment): `lead` emits `fired` exactly once, after its windup; `follow` never does; `busy` is true from the call until nothing is drawn; no input, no focus.
  - `L.goPlan(s: { animated: bool, pending: bool, dir: int }): string` (add to `lead.js`): `"now"` when `!animated` or `dir === 0`; `"flush"` when `pending` (dispatch the pending one, then this one, now); else `"lead"`.
  - `WorkspaceLead` (singleton): `spec` (= `Mode.resolved("workspaceSwitch")`), `animated` (`spec !== null && !Settings.reduceMotion`), `go(kind: string, target: string)`, `fire()`, signals `leadStarted(monitor: string, dir: int)`, `followed(monitor: string, dir: int)`. Keeps `focused` (monitor name, from `focusedmonv2` events, seeded from `Hyprland.focusedMonitor`) and `lastActive` (`{ monitor: id }`, seeded from `Hyprland.monitors`). A `workspacev2` applies to `focused`; it's swallowed (no `followed`) while that monitor is leading, else `L.followDir` decides. A 1000 ms safety timer calls `fire()` if the overlay never does.
  - `Ipc`: target `workspace`, `go(kind: string, target: string): void` → `WorkspaceLead.go`.
  - `SwitchStage` (`Scope`, placed in `shell.qml`): per screen, while `WorkspaceLead.animated`, a transparent overlay-layer `PanelWindow` (namespace `vesta-switch`, `mask: Region {}`, exclusion ignored) shown only while its overlay is `busy`, loading `spec.overlay` with `curve`, `ms`, `speed`; routes `leadStarted`/`followed` for its screen's name to `lead`/`follow`, and `fired` to `WorkspaceLead.fire`.

- [ ] **Step 1: Write the failing tests:** in `tst_lead.qml` `test_goPlan` (`{animated:false,…}` → `"now"`; `dir:0` → `"now"`; `pending:true, dir:1` → `"flush"`; else `"lead"`) and `test_repeatDuringWindupFlushes` (`goPlan({ animated: true, pending: true, dir: -1 }) === "flush"`); in `tst_modes.qml` `test_normalHasNoWorkspaceSwitch` (Normal pack's `workspaceSwitch === null`, built from source like `tst_spiderman.pack()`).
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: those FAIL.
- [ ] **Step 3: Implement** the Interfaces. `go`: build the Lua with `L.dispatchLua` (empty → warn, return); resolve `here`/`ids`/`elsewhere` from `Hyprland.focusedMonitor` and `Workspaces.forMonitor`; act on `L.goPlan`. Focusing another monitor is not a switch: its `lastActive` already equals the reported id, so `L.followDir` returns 0 (Task 1's `test_followDir`); verify live in Step 6 too.
- [ ] **Step 4: Run** `scripts/test.sh`. Expected: all pass (incl. `qmldir_test.sh`, `frames_test.sh`).
- [ ] **Step 5: Docs:** `docs/core.md`: the ModeDef table row, `WorkspaceLead`/`SwitchStage` under Core singletons, and a "Leading workspace switches" paragraph in Hyprland (sandbox read, reroute with fallback, reload restores, mouse/function/submap binds left alone).
- [ ] **Step 6: Live check (no overlay yet):** install, restart Vesta cleanly, `qs -c vesta ipc call mode set spiderman` with a temporary `workspaceSwitch` whose overlay is a `SwitchOverlay` that fires at once (not committed); `hyprctl binds -j` shows `SUPER + 1` as `exec_cmd`; `qs -c vesta ipc call workspace go focus e+1` switches, and from the highest workspace it wraps to the lowest (confirms Task 1's wrap rule; if Hyprland doesn't wrap, change `targetId` and its test); set mode normal → `SUPER + 1` back to `HL.Dispatcher(focus)`. Revert the temporary overlay.
- [ ] **Step 7: Commit** `feat(lead): workspaceSwitch seam, WorkspaceLead and SwitchStage`.

### Task 4: Spider-Man's swing

**Files:**
- Create: `modes/spiderman/Swing.qml` (the `SwitchOverlay`: phases and timing), `modes/spiderman/SwingWeb.qml` (Canvas: braided line and cone), `modes/spiderman/SwingArm.qml` (the arm images, the only file to change when the hand art is replaced), `modes/spiderman/art/swing/{frames.py,hand.svg,arm.svg,hand.png,arm.png}` (from the spike; `frames.py` writes next to itself)
- Modify: `modes/spiderman/ModePack.qml`, `modes/spiderman/qmldir`, `docs/modes/spiderman.md`
- Test: `tests/tst_spiderman.qml`

**Interfaces:**
- Consumes: `SwitchOverlay` (Task 3).
- Produces: `workspaceSwitch: ({ overlay: swing, curve: [0.5, 0, 0.3, 1.12], ms: 500 })`; `SwingArm { dir; flick; pull }` exposing `readonly property point nozzle` (where the web leaves, in its parent's coordinates) so a new hand only has to say where its shooter is.

- [ ] **Step 1: Write the failing tests** in `tst_spiderman.qml`:
  - `test_workspaceSwitch`: `pack().workspaceSwitch.curve` equals `[0.5, 0, 0.3, 1.12]`, `.ms === 500`, `.overlay` is a Component.
  - `test_leadFiresOnce`: create `Swing` (1920×1080, `curve`, `ms: 500`, `speed: 1`), `SignalSpy` on `fired`; `lead(1)`; `tryCompare(spy, "count", 1, 600)`; wait 1200 ms → still 1; `tryCompare(s, "busy", false, 2000)`.
  - `test_fastSpeedFiresSooner`: `speed: 2`, `lead(-1)` → `fired` within 250 ms.
  - `test_followNeverFires`: `follow(1)` → `busy` true at once, false within 2000 ms, `fired` count 0.
  - `test_relead`: `lead(1)` then `lead(-1)` 50 ms later → `fired` count 2 in total (the first windup fires at once rather than being dropped).
- [ ] **Step 2: Run** `scripts/test.sh`. Expected: those FAIL.
- [ ] **Step 3: Implement**, rebuilding the spike's behaviour (`spikes/swing/shell.qml`): phases `show 70 → shot 90 → stick 60 → taut 80` then `fired()` (300 ms windup), `slide` over `ms` on `Easing.BezierSpline [x1,y1,x2,y2,1,1]`, let go at `slide >= 0.5` (`loose`/`fade` 160 ms, arm out 260 ms), follow = already stuck and pulling; every duration divided by `speed`. Changes from the spike: the web gets a black ink outline (`ink #0b0b0f`, ~1.5 px wider) under the white strands and cone; the arm and web sit on the monitor's own coordinates; a **THWIP!** word (Bangers through `Theme.titleFont`, white with ink drop) pops beside the wrist for ~250 ms on `lead` only; regenerate the PNGs with `uv run modes/spiderman/art/swing/frames.py`.
- [ ] **Step 4: Run** `scripts/test.sh`. Expected: all pass.
- [ ] **Step 5: Docs** `docs/modes/spiderman.md`: the swing (what fires it, what shows the stuck web, Reduce motion), and "Replacing the hand": edit `art/swing/*.svg`, run `frames.py`, set `nozzle` in `SwingArm.qml`.
- [ ] **Step 6: Live check:** install, clean restart, mode spiderman. Through IPC only: `workspace go focus e+1` and `e-1` (arm from the correct side, web to the seam, slide in sync, let go at halfway); `go focus <a number on the other monitor>` → no arm; Settings → Reduce motion on → `go` switches with no arm. Then hand the user the hands-on list (Review Focus 1–3: mash SUPER+U, SUPER+CTRL+arrow, scroll with SUPER+wheel for the stuck web, kill Vesta and press SUPER+2).
- [ ] **Step 7: Commit** `feat(spiderman): the web swing between workspaces`.
