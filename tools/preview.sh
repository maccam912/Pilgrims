#!/bin/bash
# This runs only inside the development APK on the project emulator.
set -eu
cd "$(dirname "$0")/.."
input=${1:-.tools/preview.json}
test -s "$input"
pkg=dev.maccam912.pilgrims.debug
if [ "${2:-}" != '--reuse' ]; then
    PILGRIMS_DEBUG_SETTINGS=tools/preview.project tools/build.sh debug > .tools/preview-build.log 2>&1 || { tail -20 .tools/preview-build.log; exit 1; }
    tools/droid.sh install-plain > /dev/null
fi
test "$(tools/droid.sh shell getprop ro.kernel.qemu | tr -d '\r')" = 1
tools/droid.sh shell am force-stop "$pkg"
tools/droid.sh shell -T "run-as $pkg sh -c 'cat >files/preview.json'" < "$input"
tools/droid.sh restart
sleep 2
tools/droid.sh shot preview
tools/droid.sh logcat -d --pid="$(tools/droid.sh shell pidof "$pkg" | tr -d '\r')" -s defold | grep -E '(WARN|ERROR|SCRIPT|at line|lua:)' | tail -20 || true
