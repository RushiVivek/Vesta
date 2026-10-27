#!/usr/bin/env bash
# Keep (services/lib/keep.sh) never overwrites a file: checks a free name, the
# same file kept twice, a different file under a taken name, awkward names and
# the `known` record.
set -uo pipefail
cd "$(dirname "$0")/.."
keep="$PWD/services/lib/keep.sh"
fail=0
check() { # description, condition...
    local what="$1"; shift
    if "$@"; then :; else echo "keep: FAIL: $what"; fail=1; fi
}

root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
src="$root/src"; mkdir -p "$src"
printf 'one' > "$src/a.jpg"
printf 'two' > "$src/b.jpg"

# out, code: the printed path and the exit code of one keep.
run() {
    out="$(sh "$keep" "$@")"
    code=$?
}

# A free name; the folder is made if missing.
dir="$root/kept"
run "$dir" x.jpg "$src/a.jpg" file ""
check "free name exits 0"           test "$code" -eq 0
check "free name prints its path"   test "$out" = "$dir/x.jpg"
check "free name copied"            cmp -s "$src/a.jpg" "$dir/x.jpg"
check "no temp left"                test -z "$(find "$dir" -name '.keep.*')"

# The same contents under the same name: already there.
run "$dir" x.jpg "$src/a.jpg" file ""
check "identical exits 3"           test "$code" -eq 3
check "identical prints the file"   test "$out" = "$dir/x.jpg"
check "identical made no copy"      test ! -e "$dir/x (2).jpg"
check "no temp left (3)"            test -z "$(find "$dir" -name '.keep.*')"

# Different contents under a taken name: the next free name, the old untouched.
run "$dir" x.jpg "$src/b.jpg" file ""
check "different exits 0"           test "$code" -eq 0
check "different goes to (2)"       test "$out" = "$dir/x (2).jpg"
check "different copied"            cmp -s "$src/b.jpg" "$dir/x (2).jpg"
check "original byte-identical"     cmp -s "$src/a.jpg" "$dir/x.jpg"
run "$dir" x.jpg "$src/b.jpg" file ""
check "(2) found again"             test "$code" -eq 3 -a "$out" = "$dir/x (2).jpg"

# Awkward names are plain names, never options or code.
for n in 'with space.jpg' "it's \"q\".jpg" 'cost $HOME `id`.jpg' '-rf.jpg' '--.jpg' 'noext'; do
    run "$dir" "$n" "$src/a.jpg" file ""
    check "name [$n] exits 0"       test "$code" -eq 0
    check "name [$n] kept as is"    test "$out" = "$dir/$n" -a -f "$dir/$n"
    check "name [$n] copied"        cmp -s "$src/a.jpg" "$dir/$n"
done
printf 'three' > "$src/c"
run "$dir" noext "$src/c" file ""
check "no extension goes to (2)"    test "$out" = "$dir/noext (2)"
odd="$root/a \$b 'c\""
run "$odd" '-x.jpg' "$src/a.jpg" file ""
check "awkward folder"              test "$code" -eq 0 -a "$out" = "$odd/-x.jpg" -a -f "$odd/-x.jpg"

# `known` in the folder and still there: nothing copied.
run "$dir" other.jpg "$src/b.jpg" file "$dir/x.jpg"
check "known exits 3"               test "$code" -eq 3 -a "$out" = "$dir/x.jpg"
check "known made no copy"          test ! -e "$dir/other.jpg"

# A stale `known` (gone): copied as usual.
run "$dir" y.jpg "$src/b.jpg" file "$dir/gone.jpg"
check "stale known copies"          test "$code" -eq 0 -a "$out" = "$dir/y.jpg"

# `known` outside the folder (the profile's folder changed): copied here.
elsewhere="$root/elsewhere"; mkdir -p "$elsewhere"; cp "$src/a.jpg" "$elsewhere/z.jpg"
run "$dir" z.jpg "$src/a.jpg" file "$elsewhere/z.jpg"
check "outside known copies"        test "$code" -eq 0 -a "$out" = "$dir/z.jpg"
run "$dir-x" z.jpg "$src/a.jpg" file "$dir/z.jpg"
check "sibling prefix not inside"   test "$code" -eq 0 -a "$out" = "$dir-x/z.jpg"

# A source that can't be read: exit 1, nothing left behind.
run "$dir" bad.jpg "$src/missing.jpg" file "" 2>/dev/null
check "failed copy exits 1"         test "$code" -eq 1 -a ! -e "$dir/bad.jpg"
check "no temp left (1)"            test -z "$(find "$dir" -name '.keep.*')"

# A url is https only: a file:// one (from a crafted reply) reads nothing.
printf 'secret' > "$src/secret"
run "$dir" stolen.jpg "file://$src/secret" url "" 2>/dev/null
check "file:// url fails"           test "$code" -ne 0 -a -z "$out"
check "file:// url made nothing"    test ! -e "$dir/stolen.jpg"
check "no temp left (file://)"      test -z "$(find "$dir" -name '.keep.*')"
run "$dir" hostname url file:///etc/hostname url "" 2>/dev/null
check "file:///etc/hostname fails"  test "$code" -ne 0 -a ! -e "$dir/hostname"

[[ $fail -eq 0 ]] && echo "keep: ok"
exit $fail
