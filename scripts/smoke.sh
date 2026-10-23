#!/usr/bin/env bash
# Starts the shell for a few seconds and fails if the log shows QML errors.
# Catches broken imports and bindings that unit tests can't see.
set -uo pipefail
repo="${1:-$(cd "$(dirname "$0")/.." && pwd)}"
log="$(mktemp)"
timeout 6 qs -p "$repo" >"$log" 2>&1
if grep -E 'ERROR|TypeError|ReferenceError|is not defined|Cannot (assign|read)|is not a type|unavailable|is not installed|polish\(\) loop' "$log"; then
    echo "smoke: FAIL (full log: $log)"
    exit 1
fi
echo "smoke: ok"
rm -f "$log"
