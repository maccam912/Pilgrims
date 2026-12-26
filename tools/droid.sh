#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
device=${PILGRIMS_SERIAL:-emulator-5582}
pkg=${PILGRIMS_PACKAGE:-dev.maccam912.pilgrims.debug}
adb_device() { "${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb" -s "$device" "$@"; }
show_logs() { adb_device logcat -d -v brief -t 1000 | grep -Ei '(Dynamo|Defold|Pilgrims|ERROR:SCRIPT|AndroidRuntime|DEBUG:SCRIPT)' | grep -Ev '(BackNavigation|Wallpaper|ActivityTask|shell transition|SurfaceFlinger|Transition|Insets|PackageManager|TaskSnapshot|com.android.systemui|ImeTracker|RecentTask)' | tail -40 || true; }
capture() {
    adb_device exec-out screencap -p > ".tools/${1:-screen}.png"
    sips -Z 1280 ".tools/${1:-screen}.png" --out ".tools/${1:-screen}-small.png" >/dev/null
}
case "${1:-shot}" in
    install-plain) adb_device install -r "${2:-dist/Pilgrims/Pilgrims.apk}";;
    install)
        adb_device install -r "${2:-dist/Pilgrims/Pilgrims.apk}"
        adb_device shell am force-stop "$pkg"
        adb_device shell am start -W -n "$pkg/com.dynamo.android.DefoldActivity"
        sleep 2
        capture latest
        show_logs
        ;;
    restart)
        adb_device shell am force-stop "$pkg"
        adb_device shell am start -W -n "$pkg/com.dynamo.android.DefoldActivity"
        ;;
    logs) show_logs;;
    shot) capture "${2:-screen}";;
    *) adb_device "$@";;
esac
