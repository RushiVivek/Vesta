#!/usr/bin/env bash
# Runs every unit test. QML tests cover the pure logic in core/lib;
# shell tests cover the installer.
set -euo pipefail
cd "$(dirname "$0")/.."

# /usr/bin/qmltestrunner prints nothing on this system; call Qt's runner directly.
QT_QPA_PLATFORM=offscreen /usr/lib/qt6/bin/qmltestrunner -input tests/ -o -,txt

for t in tests/*_test.sh; do
    [[ -e "$t" ]] || continue
    bash "$t"
done
