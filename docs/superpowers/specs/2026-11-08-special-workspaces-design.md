# Special workspaces and layout picker — design

*Date: 2026-11-08. Vesta stage 5 side quest, done before themes and before
full keyboard navigation. User-decided unless marked "Claude's call".*

## Intent

Some apps should keep running without taking up a regular workspace: koto,
fooyin and ferdium stay open all day but are looked at only now and then.
Some windows are just in the way for a while (minimised). And sometimes a
terminal or a long-running command needs to be within reach without
living on a workspace (scratchpad). Hyprland's special workspaces do all
three; Vesta gives each a key, the background apps a small picker, and Alt+Tab
a way into them.

Separately, the user wants to switch the current workspace's tiling layout
with an Alt+Tab-style hold-and-tap picker.

Success: SUPER+B, pick fooyin, it slides in (started first if it wasn't
running); SUPER+H a window away and SUPER+H it back; SUPER+S pulls up the
terminal left running there; Alt+Tab reaches a window hidden in any of them;
SUPER+Alt+Tab, tap, let go, and the workspace is in master layout.

## Goals

### 1. Background apps (named special workspaces)

- A **fixed list** of entries, edited in Settings (section 6). Each entry:
  - **name** — shown in the menu and launcher; also the special workspace
    name (`special:<name>`), so it must be non-empty, unique, and made only of
    characters Hyprland accepts in a workspace name *(Claude's call: letters,
    digits, `-` and `_`; Settings refuses anything else)*.
  - **command** — what starts it (run through `sh -c`).
  - **window class** — how Vesta knows the app's window *(Claude's call: the
    entry needs this because the command alone can't identify the window,
    e.g. `koto serve`)*. Settings may offer to fill it from a currently open
    window.
- **SUPER+B** opens a small menu on the focused monitor listing the entries,
  each with a mark when it's running. Picking one:
  - running → that special workspace is shown on the focused monitor (if it
    is already the one shown, it's hidden again — *Claude's call*); if its
    window is minimised, it's pulled back out of `special:minimized` into
    its own special workspace first, then shown (user-decided; the same
    from the launcher row);
  - not running → its command runs, and the special workspace is shown; the
    window lands there when it appears.
  - Mouse and keyboard both work: arrows, Enter, Esc, and *(Claude's call)*
    number keys 1–9 for the first nine.
- **Any window whose class matches an entry is moved to that entry's special
  workspace when it opens**, silently, wherever it was started from (the
  user's autostart, the launcher, a terminal). Vesta does this itself; it does
  not write Hyprland window rules (Vesta never edits the user's config).
- **A matching window moved out to a regular workspace is pulled back** to its
  special workspace (user-decided). So the rule is kept, not only applied on
  open: Vesta also checks when a window changes workspace.
- *(Claude's call)* Vesta also sweeps all open windows when it starts and when
  the list is saved in Settings, so anything autostarted before the shell, or
  matching a newly added entry, gets put in place.
- *(Claude's call)* SUPER+H on a background app's window minimises it like any
  other window; it isn't pulled back out of `special:minimized` (only regular
  workspaces count as "out"). Restoring it from minimised sends it to the
  regular workspace, and it's then pulled back to its own special workspace.
- "Running" in the menu means a window with that class exists anywhere.
- The **launcher** lists each entry as its own row ("Show <name>", kind
  "Background app", Claude's call on the wording), doing the same as picking
  it in the menu. Only when the component is installed.

### 2. Minimised

- One special workspace, `special:minimized` *(Claude's call on the name)*.
- **SUPER+H** on the focused window:
  - on a regular workspace, or in any other special workspace → it moves to
    `special:minimized`, silently;
  - in `special:minimized` while that is shown → it moves back to the
    **regular workspace active on that monitor** (the one you were on before
    opening it), and `special:minimized` is hidden.
- **SUPER+Shift+H** shows / hides `special:minimized` on the focused monitor.

### 3. Scratchpad

- One special workspace, `special:scratchpad` *(Claude's call on the name)*.
- **SUPER+S** shows / hides it on the focused monitor — also when empty, so
  you see the blurred workspace behind and can open a terminal there.
- Nothing is started automatically; whatever you open there stays.
- The blur behind special workspaces is Hyprland's `decoration:blur:special`
  (currently off on this machine). It's a line in the user's own config,
  documented, not set by Vesta.

### 4. Alt+Tab reaches special workspaces

- Alt+Tab (scope "All workspaces") now includes windows in special workspaces
  — background apps, minimised, scratchpad, and any other special workspace
  the user made themselves.
- *(Claude's call)* Special-workspace windows are listed on **every**
  monitor's Alt+Tab, not just the monitor Hyprland last showed that special
  workspace on (that would make a window minimised on one screen vanish from
  another's Alt+Tab, against the anti-goal).
- Picking one shows its special workspace **on the monitor Alt+Tab is on** and
  focuses the window. The window stays where it is (it is not restored).
- *(Claude's call)* Order: special-workspace windows come after all regular
  windows, most recently used first among themselves, so Alt+Tab's quick tap
  never pulls up the scratchpad or a minimised window. Exception: windows of
  a special workspace that is shown on that monitor right now are ordered
  with the regular ones.
- Scope "This workspace" stays as it is: only the active regular workspace.
- The overview's focus and grid views still leave special workspaces out.
- *(Claude's call)* A window in a special workspace shows a small badge (e.g.
  the special workspace's name) in the switcher, so it's clear it will pull
  something up.

### 5. Layout picker

- Hyprland 0.57 has four tiling layouts: **dwindle, master, scrolling,
  monocle**. Each workspace can have its own, changed at runtime with
  `hl.workspace_rule({ workspace = …, layout = … })` (the wiki's own
  layout-cycling snippet does this).
- **SUPER+Alt+Tab** opens, on the focused monitor, a strip of the four layout
  **names** (no diagrams), the current one highlighted. Tab steps forward,
  Shift+Tab back; letting go of SUPER or Alt applies the highlighted layout to
  the current workspace; Esc cancels. The same feel as Alt+Tab, including
  the "release was missed" handling it already has.
- It changes only the workspace in focus — a special workspace if one is
  shown on that monitor (the wiki snippet shows how), otherwise the regular one.
- *(Claude's call)* The choice is not remembered across a Hyprland reload or
  a re-login; workspaces go back to `general:layout`.
- *(Claude's call)* A quick tap (press and release at once) moves to the next
  layout, like Alt+Tab's quick tap goes to the previous window.

### 6. Settings: "Special workspaces" page

- A new page in Settings, shown when the component is installed.
- Background apps: the list of entries, each editable (name, command, window
  class), with add and remove. Saved as one setting
  (`specialApps`, `[{ name, command, class }]`, always the whole list, like
  `hotCorners`).
- *(Claude's call)* Nothing else on the page for now (no options for
  minimised or scratchpad).
- Settings' launcher row "Open Special workspaces settings" comes for free
  from the existing page list.

### 7. Keybinds (decided)

| Key | Does |
|---|---|
| SUPER+B | Background apps menu |
| SUPER+S | Show / hide scratchpad |
| SUPER+H | Minimise / restore the focused window |
| SUPER+Shift+H | Show / hide minimised |
| SUPER+Alt+Tab | Layout picker (Shift+Tab inside it steps back) |
| SUPER+, | Quick settings (moved from SUPER+S, already done) |
| SUPER+Shift+, | Settings (already done) |

All checked free on 2026-11-08. They go in `~/.config/hypr/binds/*.lua` as
`qs -c vesta ipc call …` lines, added with the user's OK and documented in
the component doc and `docs/ipc.md`.

## Non-goals

- The four shared directional special workspaces (top/left/right/bottom)
  from the overview spec — dropped for now.
- Special workspaces in the overview's focus or grid views.
- Remembering layouts per workspace.
- Per-entry options beyond name / command / class (autostart, size, float).
- Starting background apps at login — the user's autostart already starts
  what it starts; whatever comes up gets moved into place by class.

## Anti-goals

- Vesta writing to the user's Hyprland config.
- A background app's window landing on a regular workspace and staying there.
- SUPER+H losing a window (it must always be reachable through SUPER+Shift+H
  or Alt+Tab).
- The layout picker or menu stealing a key the user already uses.

## Constraints

- Hyprland 0.57, Lua config. Dispatches go through `Hypr.dispatch("<Lua>")`;
  known: `hl.dsp.workspace.toggle_special(name)`,
  `hl.dsp.window.move({ window, workspace, follow })`. Whether
  `hl.workspace_rule(...)` and a move to `special:<name>` go through the same
  path must be tried with `hyprctl dispatch '<lua>'` before relying on it.
- Special workspaces have negative ids; `services/Windows.qml` and
  `services/lib/overview.js` filter them out today (`workspace > 0`) for both
  the overview and Alt+Tab — only the Alt+Tab path changes.
- Alt+Tab's open/close and keyboard handling (`AltTabControl.qml`) is the
  model for the layout picker: hold-modifier release detection, the "missed
  release" fallback, acting only after the keyboard is let go.
- Every component installable on its own; launcher rows and the Settings page
  appear only when the component is installed.
- Pure logic (entry validation, which way SUPER+H goes, picker cycling,
  Alt+Tab list with specials) in a `.js` lib with tests, like the others.

## Left to the builder

- Component name and file layout *(Claude's lean: one new component,
  `specials`, holding the background-apps menu, minimise/scratchpad IPC and
  the layout picker; Alt+Tab changes stay in `overview`)*.
- The menu's and the picker's exact look, sized and placed like the existing
  Alt+Tab switcher.
- IPC target and function names.
- How a just-started app's window is matched when its class only appears
  after the title (re-check on class change).
