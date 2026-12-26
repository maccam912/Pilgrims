#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
export ANDROID_HOME=${ANDROID_HOME:-$HOME/Library/Android/sdk}
mkdir -p .tools/avds
export ANDROID_AVD_HOME="$PWD/.tools/avds"
if [ ! -f "$ANDROID_AVD_HOME/pilgrims.ini" ]; then
    echo no | "$ANDROID_HOME/cmdline-tools/latest/bin/avdmanager" create avd -n pilgrims -k "system-images;android-35;google_apis;arm64-v8a" -d pixel_7
fi
exec "$ANDROID_HOME/emulator/emulator" -avd pilgrims -no-window -no-snapshot -no-boot-anim -no-audio -gpu "${PILGRIMS_GPU:-host}" -port "${PILGRIMS_PORT:-5582}" -cores 4 -memory 3072 -camera-front none -camera-back none -no-metrics
