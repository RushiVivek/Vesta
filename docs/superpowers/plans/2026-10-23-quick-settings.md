# Quick Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A `quicksettings` component: a panel under the bar with toggles (Wi-Fi, Bluetooth, DND, caffeine, power profile, night light), volume/brightness sliders, a CPU/memory/temperature row, a battery row, and Wi-Fi/Bluetooth lists for connecting and pairing.

**Architecture:** New services in `services/` (Bluetooth, PowerProfile, Caffeine, NightLight, SysStats, QuickSettings open-state) plus extensions to Network and Brightness; pure logic in `services/lib/*.js` with qmltestrunner tests. The panel is `components/quicksettings/`, built like `components/notifications/HistoryPanel.qml` (PanelWindow + HyprlandFocusGrab + `ModeSurface { kind: "panel" }`). The bar opens it through the `QuickSettings` singleton, only when the component is installed.

**Tech Stack:** Quickshell 0.3.2 (QML, Qt 6), `Quickshell.Networking`, `Quickshell.Bluetooth`, `Quickshell.Services.UPower` (`PowerProfiles`), `Quickshell.Wayland` (`IdleInhibitor`), `Quickshell.Hyprland`, hyprsunset, brightnessctl, Hyprland 0.56 (Lua config).

**Spec:** `docs/superpowers/specs/2026-10-23-quick-settings-design.md`

## Global Constraints

- Every colour/font/size from `Theme`; motion only through `ModeSurface`; input never waits for animation.
- Small files, one job each; comments say *why*; pure logic in `.js` (`.pragma library`) with tests in `tests/tst_<name>.qml`.
- Every runtime-loaded folder has a `qmldir` (`tests/qmldir_test.sh` enforces it).
- A bar-only install runs no quick-settings code and starts no Bluetooth/network scanning.
- Scanning (Wi-Fi scanner, Bluetooth discovery) only while that list is open; SysStats polls only while shown, every 2000 ms.
- Night light temperature 4500 K; on/off saved as `nightLight` in `settings.json`, re-applied at start. Caffeine always starts off.
- Terminal for code pairing: `kitty -e bluetuith`, one constant in `services/Bluetooth.qml` (`terminalCommand`).
- Keybind SUPER+S → `qs -c vesta ipc call quicksettings toggle`; the edit to `~/.config/hypr` needs the user's OK first.
- Tests: `scripts/test.sh` (QML tests, install, qmldir) and `scripts/smoke.sh` must pass after every task.
- Review the staged diff before every commit; commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. A Wi-Fi network appearing twice (2.4 and 5 GHz under one name) shows once, the strongest — test in Task 2 (`test_sortNetworksDedupes`).
2. A scan refresh while typing a Wi-Fi password must not clear the field or collapse the row — the password row is keyed by network name, not list index (Task 4, live check).
3. A Bluetooth device with no name (address only) still shows something readable — `deviceLabel()` falls back to the address (Task 2, `test_deviceLabelFallsBack`).
4. `/proc/stat` read only once gives no CPU % yet: show "–", never NaN or 100 % (Task 6, `test_cpuPercentNeedsTwoSamples`).
5. Machines without hyprsunset, a battery, a backlight or Bluetooth hide those parts instead of showing broken ones (each owning task, live check with the dependency faked missing where possible).

---

### Task 1: Component skeleton, open state, IPC

**Files:**
- Modify: `core/lib/registry.js` (add `"quicksettings"` to `ALL_COMPONENTS`, after `"osd"`)
- Create: `services/QuickSettings.qml`
- Create: `components/quicksettings/{Main.qml,Panel.qml,qmldir,deps}`
- Create: `docs/components/quicksettings.md`
- Test: `tests/tst_registry.qml` (add one case)

**Interfaces:**
- Produces: singleton `QuickSettings` with `property bool open`, `property string view` (`"main"`, `"wifi"`, `"bluetooth"`), `function toggle()`, `function close()`, `function show(view: string)` (opens if closed). Same 300 ms `closedAt` guard as `Notifs.toggleHistory` (a bar click right after a click-outside close must not reopen). Closing resets `view` to `"main"`.
- Produces: IPC target `quicksettings` with `toggle()`, `open()`, `close()`.
- Produces: `Panel.qml` — top-right PanelWindow, width 360, like `HistoryPanel.qml` (focus grab, Esc closes, `Linger` while closing, `ModeSurface { kind: "panel" }`); its content area swaps on `QuickSettings.view`. Header row: "Quick settings" + date (`ddd, MMM d`).

- [ ] **Step 1: Test** `test_quickSettingsIsAComponent`: `compare(R.ALL_COMPONENTS.indexOf("quicksettings") !== -1, true)`.
- [ ] **Step 2:** `scripts/test.sh` → FAIL on that test.
- [ ] **Step 3:** Implement the files above. `deps`: `quickshell networkmanager bluez bluez-utils power-profiles-daemon hyprsunset bluetuith brightnessctl pipewire kitty`.
- [ ] **Step 4:** `scripts/test.sh` → all pass; `scripts/smoke.sh` → ok; `qs -p .` then `qs -p . ipc call quicksettings toggle` opens an (empty) panel, again closes it, Esc and click-outside close it.
- [ ] **Step 5:** Commit `feat: quicksettings component skeleton`.

### Task 2: Device lists logic, Network and Bluetooth services

**Files:**
- Create: `services/lib/devices.js`, `tests/tst_devices.qml`
- Modify: `services/Network.qml`
- Create: `services/Bluetooth.qml`

**Interfaces:**
- `devices.js`:
  - `sortNetworks(list)` — items `{ name, connected, known, strength, secure, ref }`; drop empty names; one entry per name (the connected one, else the strongest); order connected, then known, then the rest; within a group by `strength` descending, then name.
  - `sortDevices(list)` — items `{ name, address, connected, paired, ref }`; order connected, paired, others; within a group by label alphabetically.
  - `deviceLabel(name, address)` → `name` trimmed, or `address` when empty.
  - `nextProfile(current, hasPerformance)` — `"power-saver"` → `"balanced"` → `"performance"` → `"power-saver"`; skips `"performance"` when `hasPerformance` is false.
- `Network` adds: `readonly property bool wifiOn` (= `Networking.wifiEnabled`), `function setWifiOn(on: bool)`, `property bool scanning` (drives `wifi.scannerEnabled`), `readonly property var networks` (`sortNetworks` over the Wi-Fi device's networks; `ref` = the `WifiNetwork`), `function join(net, password: string)` (`connect()` when known or open, else `connectWithPsk(password)`), `function forget(net)`, `signal failed(string name)` (from each network's `connectionFailed`). Existing properties unchanged.
- `Bluetooth` (new singleton): `readonly property var adapter` (`Bluetooth.defaultAdapter`), `readonly property bool available` (adapter exists), `readonly property bool on`, `function setOn(on: bool)`, `property bool discovering` (drives `adapter.discovering`), `readonly property var devices` (`sortDevices`), `readonly property var connectedDevice` (first connected or null), `function activate(dev)` (connected → disconnect; paired → connect; else pair then connect when `paired` turns true), `function forget(dev)`, `function pairInTerminal()` (runs `terminalCommand`), `signal pairFailed(var dev)` (a pairing that ends with `paired` still false), `readonly property var terminalCommand: ["kitty", "-e", "bluetuith"]`.

- [ ] **Step 1: Tests** in `tst_devices.qml`:
  - `test_sortNetworksOrder` — `[{name:"B",known:false,strength:90},{name:"A",known:true,strength:20},{name:"C",connected:true,strength:10}]` → names `["C","A","B"]`.
  - `test_sortNetworksDedupes` — two `"Home"` entries strengths 40 and 80 → one `"Home"` with strength 80; a connected `"Home"` at 30 wins over 80.
  - `test_sortNetworksDropsHidden` — name `""` removed.
  - `test_sortDevicesOrder` — connected, then paired, then nearby; alphabetical inside.
  - `test_deviceLabelFallsBack` — `deviceLabel("  ", "AA:BB")` → `"AA:BB"`; `deviceLabel(" Buds ", "x")` → `"Buds"`.
  - `test_nextProfile` — saver→balanced→performance→saver; with `hasPerformance=false`, balanced→saver.
- [ ] **Step 2:** run → FAIL (functions missing).
- [ ] **Step 3:** implement `devices.js`, then the services.
- [ ] **Step 4:** `scripts/test.sh` pass; `scripts/smoke.sh` ok.
- [ ] **Step 5:** Commit `feat: network and bluetooth services for quick settings`.

### Task 3: Toggles (tiles) and their services

**Files:**
- Create: `services/PowerProfile.qml`, `services/Caffeine.qml`, `services/NightLight.qml`
- Modify: `core/Settings.qml` (`nightLight` bool, default false, documented like the others), `docs/core.md`, `README.md` settings list
- Create: `components/quicksettings/{Tile.qml,Tiles.qml,CaffeineInhibitor.qml}`

**Interfaces:**
- `PowerProfile`: `readonly property string profile` (`"power-saver"|"balanced"|"performance"` from `PowerProfiles.profile`), `readonly property bool hasPerformance`, `function cycle()` (`devices.js nextProfile`), `readonly property string label` ("Power saver"/"Balanced"/"Performance").
- `Caffeine`: `property bool on: false`, `function toggle()`.
- `CaffeineInhibitor.qml`: a 1×1 transparent, click-through (`mask: Region {}`), `exclusionMode: Ignore` PanelWindow on the Background layer, with `IdleInhibitor { window: <it>; enabled: Caffeine.on }`, created by `Main.qml`. *(An inhibitor needs a mapped surface; the panel isn't always open.)*
- `NightLight`: `readonly property bool available` (`command -v hyprsunset` checked once at start), `readonly property bool on` (= `Settings.nightLight`), `function toggle()`, a `Process { command: ["hyprsunset", "-t", "4500"]; running: available && on }`.
- `Tile.qml`: `property string icon, title, subtitle; property bool on; property bool hasMore; signal clicked; signal moreClicked` — on look = accent background, `onAccent` text.
- `Tiles.qml`: the 2-column grid in this order: Wi-Fi (more → `QuickSettings.show("wifi")`), Bluetooth (more → `"bluetooth"`, hidden when `!Bluetooth.available`), Do not disturb (a `Loader` active only when notifications are installed, as in `components/bar/Bell.qml`), Caffeine, Power profile (subtitle = label; "on" when not balanced), Night light (hidden when `!NightLight.available`). Subtitles: connected network / device name, else "On"/"Off".

- [ ] **Step 1:** No new pure logic here (profile cycling is tested in Task 2), so no new unit test; implement.
- [ ] **Step 2:** `scripts/test.sh`, `scripts/smoke.sh`; live: each tile toggles the real thing (`nmcli radio wifi`, `bluetoothctl show | grep Powered`, `powerprofilesctl get`, `pgrep hyprsunset`); caffeine checked by a throwaway `qs -p` script with `IdleMonitor { timeout: 5; respectInhibitors: true }` that stays non-idle with caffeine on and goes idle with it off (hands off the keyboard for 6 s). Restart the shell with night light on → it comes back on; caffeine comes back off.
- [ ] **Step 3:** Commit `feat: quick settings toggles`.

### Task 4: Wi-Fi list

**Files:**
- Create: `components/quicksettings/{ListPage.qml,WifiList.qml,WifiRow.qml}`

**Interfaces:**
- `ListPage.qml`: `property string title; default property alias content` — a `‹ <title>` back row (`QuickSettings.show("main")`) and a scrolling body. While shown it sets `Network.scanning` / `Bluetooth.discovering` through the page that uses it (`onVisibleChanged`), off when hidden or the panel closes.
- `WifiRow.qml`: one network; click → connected: nothing; known/open: `Network.join(net, "")`; secured and unknown: expands an inline password field + Join (Enter joins). Shows "Connecting…" while `net.stateChanging`; on `Network.failed(name)` for this row: "Wrong password or failed — try again", field kept and focused. Right side: lock for secured, "Saved"/"Connected" text, and a "Forget" action for known networks.
- The expanded row is tracked by **network name** in `WifiList` (`property string expanded`), so a list refresh keeps it open with its text.

- [ ] **Step 3:** implement (the sorting is tested in Task 2).
- [ ] **Step 4:** `scripts/test.sh`, `scripts/smoke.sh`; live: list fills within a few seconds of opening; `Network.scanning` turns false on back and on close (check with a temporary log line, removed before commit); join a saved network; type a wrong password into a secured one → error, text kept; the list refreshing while typing keeps the field.
- [ ] **Step 5:** Commit `feat: quick settings wifi list`.

### Task 5: Bluetooth list

**Files:**
- Create: `components/quicksettings/{BluetoothList.qml,BluetoothRow.qml}`

**Interfaces:**
- Consumes `Bluetooth` (Task 2), `ListPage` (Task 4).
- `BluetoothRow.qml`: label from `deviceLabel`, status ("Connected · 80 %" when `batteryAvailable`, "Paired", "Pairing…", or nothing for nearby); click → `Bluetooth.activate(dev)`; "Forget" for paired. After `Bluetooth.pairFailed(dev)` for this row: "Needs a code — pair in bluetuith" button → `QuickSettings.close()` then `Bluetooth.pairInTerminal()`.
- Discovery on while the page is visible.

- [ ] **Step 3:** implement.
- [ ] **Step 4:** tests + smoke; live: connect/disconnect a paired device (the user's headphones if around; otherwise check with `bluetoothctl info` that state flips), nearby list appears while open and discovery stops on close (`bluetoothctl show | grep Discovering`). Code-pairing path: the user tries a phone; the agent can only check the button runs `kitty -e bluetuith`.
- [ ] **Step 5:** Commit `feat: quick settings bluetooth list`.

### Task 6: Sliders, system row, bottom row

**Files:**
- Modify: `services/Brightness.qml` (add `function set(level: real)`: latest target wins while `brightnessctl` runs, like `pending`; `--min-value=1`)
- Create: `services/lib/sysstats.js`, `tests/tst_sysstats.qml`, `services/SysStats.qml`
- Create: `components/quicksettings/{Slider.qml,StatsRow.qml,BottomRow.qml}`

**Interfaces:**
- `sysstats.js`:
  - `cpuSample(statText)` → `{ idle, total }` from the `cpu ` line of `/proc/stat` (idle = idle + iowait).
  - `cpuPercent(prev, cur)` → 0..1, or `-1` when `prev` is null or totals didn't move.
  - `memory(meminfoText)` → `{ usedKb, totalKb }` (used = MemTotal − MemAvailable), `null` if missing.
  - `pickTemp(lines)` — lines `"<type> <millidegrees>"`; prefer type `x86_pkg_temp`, then one starting `TCPU`, then `k10temp`, then `coretemp`, then `acpitz`, then the first; returns °C rounded, or `-1`.
  - `memLabel(usedKb, totalKb)` → `"6.1 / 15.4 GB"` (GiB, one decimal).
- `SysStats`: `property bool wanted` (the panel binds it to `QuickSettings.open`), `readonly property real cpu` (-1 until two samples), `readonly property string memory`, `readonly property int temp`; a 2000 ms Timer running only while `wanted`, reading `/proc/stat`, `/proc/meminfo` and `for z in /sys/class/thermal/thermal_zone*; do echo "$(cat $z/type) $(cat $z/temp)"; done`.
- `Slider.qml`: `property string icon; property real value; signal moved(real v)`; drag and click set, wheel ±5 %; shows %.
- Panel order under the tiles: volume slider (`Audio.setVolume`, icon from `Icons.volume`, click icon mutes), brightness slider (hidden when `!Brightness.available`), `StatsRow` ("CPU 12 % · 6.1 / 15.4 GB · 54 °C"; "–" for unknown values; not clickable yet), `BottomRow`: battery icon + `% · <time left>` when `Battery.present` (hidden otherwise); Settings and Power buttons are not built yet (they appear when those components exist).

- [ ] **Step 1: Tests** in `tst_sysstats.qml`:
  - `test_cpuSample` — `"cpu  100 0 50 800 50 0 0 0 0 0\ncpu0 ..."` → `{ idle: 850, total: 1000 }`.
  - `test_cpuPercent` — prev `{idle:850,total:1000}`, cur `{idle:900,total:1100}` → `0.5`.
  - `test_cpuPercentNeedsTwoSamples` — `cpuPercent(null, cur)` → `-1`; same totals → `-1`.
  - `test_memory` — `"MemTotal: 16000000 kB\nMemAvailable: 10000000 kB\n"` → `{ usedKb: 6000000, totalKb: 16000000 }`; garbage → `null`.
  - `test_pickTemp` — `["acpitz 69000","TCPU_PCI 80000","x86_pkg_temp 74000"]` → `74`; `["acpitz 69000"]` → `69`; `[]` → `-1`.
  - `test_memLabel` — `memLabel(6396314, 16148480)` → `"6.1 / 15.4 GB"`.
- [ ] **Step 2:** run → FAIL.
- [ ] **Step 3:** implement.
- [ ] **Step 4:** tests + smoke; live: sliders move volume/brightness (check with `wpctl get-volume @DEFAULT_AUDIO_SINK@`, `brightnessctl -m`), stats update while open and the timer stops when closed.
- [ ] **Step 5:** Commit `feat: quick settings sliders and status rows`.

### Task 7: Bar integration and docs

**Files:**
- Modify: `components/bar/Indicators.qml` (Bluetooth glyph after network, shown when `Bluetooth.available && Bluetooth.on`, accent when a device is connected; network and Bluetooth glyphs clickable → `QuickSettings.toggle()` only when `Registry.components` has `"quicksettings"`), `services/lib/icons.js` + `tests/tst_icons.qml` (`bluetooth(on, connected)` → off/on/connected glyphs), `components/bar/deps` (add `bluez`), `docs/components/bar.md`, `docs/components/quicksettings.md` (finish: parts, services, IPC, deps, how a mode hooks in)

- [ ] **Step 1: Test** `test_bluetoothIcon` — three distinct glyphs for `(false,false)`, `(true,false)`, `(true,true)`.
- [ ] **Step 2:** run → FAIL. **Step 3:** implement. **Step 4:** tests + smoke; live: clicking network/Bluetooth icons toggles the panel; `./install.sh --dest <tmp> --components bar --no-deps` and run it: no Bluetooth scanning, icons not clickable.
- [ ] **Step 5:** Commit `feat: bar opens quick settings; bluetooth indicator`.

### Task 8: Keybind and install (needs the user's OK)

- [ ] **Step 1:** Ask the user before editing `~/.config/hypr/binds/system.lua`: add `hl.bind("SUPER + S", hl.dsp.exec_cmd("qs -c vesta ipc call quicksettings toggle"), { submap_universal = true })`.
- [ ] **Step 2:** On a yes: edit, `hyprctl reload`, `hyprctl configerrors` empty; `./install.sh` (installs `hyprsunset` via pacman if missing — it asks for sudo); restart `qs -c vesta -d`; SUPER+S toggles the panel.
