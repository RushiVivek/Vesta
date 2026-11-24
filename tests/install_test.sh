#!/usr/bin/env bash
# Installs into throwaway folders and checks only what was asked for lands.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
check() { # description, condition...
    local what="$1"; shift
    if "$@"; then :; else echo "install: FAIL: $what"; fail=1; fi
}
# Mode cursor themes install into $XDG_DATA_HOME/icons: keep them out of the
# real one.
export XDG_DATA_HOME="$(mktemp -d)"
# No install here may reach the real Darwan (or its pkexec prompt): a stub
# darwan first on PATH logs its arguments instead.
stubs="$(mktemp -d)"
stub_log="$stubs/log"
export stub_log
stub_darwan() { # exit status
    printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "$stub_log"\nexit %s\n' "$1" > "$stubs/darwan"
    chmod +x "$stubs/darwan"
    : > "$stub_log"
}
stub_darwan 0
export PATH="$stubs:$PATH"
json() { python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])), separators=(",",":")))' "$1"; }

dest="$(mktemp -d)"
./install.sh --components bar --modes normal --dest "$dest" --no-deps >/dev/null
check "bar installed"            test -f "$dest/components/bar/Main.qml"
check "core installed"           test -f "$dest/core/Mode.qml"
check "keep script installed"    test -f "$dest/services/lib/keep.sh"
check "debug mode not installed" test ! -e "$dest/modes/debug"
check "matugen templates installed" test -f "$dest/extras/matugen/vesta-dark.json" -a -f "$dest/extras/matugen/vesta-light.json"
check "tests not installed"      test ! -e "$dest/tests"
check "installed.json (bar)"     test "$(json "$dest/installed.json")" = '{"components":["bar"],"modes":["normal"]}'

dest="$(mktemp -d)"
./install.sh --modes debug --dest "$dest" --no-deps >/dev/null
modes_of() { python3 -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1]))["modes"], separators=(",",":")))' "$1"; }
check "normal added to modes"    test "$(modes_of "$dest/installed.json")" = '["normal","debug"]'

dest="$(mktemp -d)"
./install.sh --modes spiderman --dest "$dest" --no-deps >/dev/null
check "spiderman pack installed" test -f "$dest/modes/spiderman/ModePack.qml" -a -f "$dest/modes/spiderman/matugen.json"
check "spiderman cursor installed" test -f "$XDG_DATA_HOME/icons/vesta-spider/index.theme" -a -f "$XDG_DATA_HOME/icons/vesta-spider/hyprcursors/default.hlc" -a -L "$XDG_DATA_HOME/icons/vesta-spider/cursors/left_ptr"
check "spiderman font and art installed" test -f "$dest/modes/spiderman/fonts/Bangers-Regular.ttf" -a -f "$dest/modes/spiderman/art/halftone.png"

export XDG_DATA_HOME="$(mktemp -d)"
./install.sh --modes normal --dest "$(mktemp -d)" --no-deps >/dev/null
check "no cursor without the mode" test ! -e "$XDG_DATA_HOME/icons/vesta-spider"

# A cursor theme of the user's with a mode theme's name is left alone; the
# mode's own is updated, and removed with the mode.
export XDG_DATA_HOME="$(mktemp -d)"
mkdir -p "$XDG_DATA_HOME/icons/vesta-spider"
echo mine > "$XDG_DATA_HOME/icons/vesta-spider/index.theme"
dest="$(mktemp -d)"
./install.sh --modes spiderman --dest "$dest" --no-deps >/dev/null 2>&1
check "a user's same-named theme is kept" test "$(cat "$XDG_DATA_HOME/icons/vesta-spider/index.theme")" = mine
rm -rf "$XDG_DATA_HOME/icons/vesta-spider"
./install.sh --modes spiderman --dest "$dest" --no-deps >/dev/null
touch "$XDG_DATA_HOME/icons/vesta-spider/old-file"
./install.sh --modes spiderman --dest "$dest" --no-deps >/dev/null
check "the mode's theme is replaced on reinstall" test -f "$XDG_DATA_HOME/icons/vesta-spider/index.theme" -a ! -e "$XDG_DATA_HOME/icons/vesta-spider/old-file"
other="$(mktemp -d)"
./install.sh --modes normal --dest "$other" --no-deps >/dev/null
check "another install leaves the theme" test -f "$XDG_DATA_HOME/icons/vesta-spider/index.theme"
./install.sh --modes normal --dest "$dest" --no-deps >/dev/null
check "the theme goes with the mode" test ! -e "$XDG_DATA_HOME/icons/vesta-spider"
# An install from before themes were marked: same index.theme as the repo's.
mkdir -p "$XDG_DATA_HOME/icons/vesta-spider"
cp modes/spiderman/cursor/vesta-spider/index.theme "$XDG_DATA_HOME/icons/vesta-spider/"
./install.sh --modes spiderman --dest "$dest" --no-deps >/dev/null
check "an unmarked older copy is updated" test -f "$XDG_DATA_HOME/icons/vesta-spider/hyprcursors/default.hlc"

dest="$(mktemp -d)"
./install.sh --components nope --dest "$dest" --no-deps >/dev/null 2>&1
code=$?
check "unknown name exits 2"     test "$code" -eq 2
check "unknown name copies nothing" test -z "$(ls -A "$dest")"

# A non-empty folder that isn't a previous install (e.g. --dest ~ by mistake)
# must be left alone: the installer deletes folders named core, modes, ...
dest="$(mktemp -d)"; mkdir "$dest/core"; touch "$dest/core/mine"
./install.sh --dest "$dest" --no-deps >/dev/null 2>&1
code=$?
check "foreign dest refused"     test "$code" -eq 2
check "foreign dest untouched"   test -f "$dest/core/mine"
./install.sh --dest "$dest" --no-deps --force >/dev/null 2>&1
check "--force installs anyway"  test -f "$dest/installed.json"

# No --modes: every mode but the test-only debug.
for c in overview hotcorners power launcher sysmon phone specials visitor; do
    dest="$(mktemp -d)"
    ./install.sh --components "$c" --dest "$dest" --no-deps >/dev/null
    check "$c installed"         test -d "$dest/components/$c"
    check "installed.json ($c)"  test "$(json "$dest/installed.json")" = "{\"components\":[\"$c\"],\"modes\":[\"normal\",\"spiderman\"]}"
done

# Spider-Man's lock sprites are imported from the sheets in ~/Pictures.
home="$(mktemp -d)"
sheets="$home/Pictures/X/Marvel Cosmic Invasion/Spider-Man"
mkdir -p "$sheets"; touch "$sheets/Web.png"
stub_darwan 0
HOME="$home" ./install.sh --modes spiderman --dest "$(mktemp -d)" --no-deps >/dev/null
check "sprites imported from the sheets" test "$(cat "$stub_log")" = "sprites import spider-man $sheets --skip-unchanged"
stub_darwan 0
HOME="$(mktemp -d)" ./install.sh --modes spiderman --dest "$(mktemp -d)" --no-deps >/dev/null
check "no sheets: install ok" test $? -eq 0
check "no sheets: no import" test ! -s "$stub_log"
stub_darwan 0
HOME="$home" ./install.sh --modes normal --dest "$(mktemp -d)" --no-deps >/dev/null
check "no Spider-Man mode: no import" test ! -s "$stub_log"
stub_darwan 1
HOME="$home" ./install.sh --modes spiderman --dest "$(mktemp -d)" --no-deps >/dev/null 2>&1
check "a failed import still installs" test $? -eq 0
check "the failed import was tried" test -s "$stub_log"

# The import's report is one line however much darwan says.
printf '#!/usr/bin/env bash\necho "warning one" >&2\necho "installed 9 suits"\n' > "$stubs/darwan"
out="$(HOME="$home" ./install.sh --modes spiderman --dest "$(mktemp -d)" --no-deps 2>&1)"
check "the import reports on one line" test "$(printf '%s\n' "$out" | sed -n '/^lock:/,$p' | wc -l)" -eq 1

[[ $fail -eq 0 ]] && echo "install: ok"
exit $fail
