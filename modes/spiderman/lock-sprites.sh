#!/usr/bin/env bash
# Imports Spidey's lock-screen frames into Darwan's spider-man theme from the
# Cosmic Invasion sheets in ~/Pictures (the folder holding Web.png, found the
# way sprites/build.py finds it). Run by install.sh; never fails the install,
# and --skip-unchanged keeps a reinstall from asking for a password.
set -uo pipefail
command -v darwan >/dev/null || exit 0
web="$(find "$HOME/Pictures" -path '*Marvel Cosmic Invasion*' -name Web.png -print -quit 2>/dev/null)"
if [[ -z "$web" ]]; then
    echo "lock: no Cosmic Invasion sheets in ~/Pictures, Spidey won't be on the lock"
    exit 0
fi
if ! out="$(darwan sprites import spider-man "$(dirname "$web")" --skip-unchanged 2>&1)"; then
    echo "lock: couldn't import Spidey's sprites (${out//$'\n'/; })"
    exit 0
fi
[[ -n "$out" ]] && echo "lock: ${out//$'\n'/; }"
exit 0
