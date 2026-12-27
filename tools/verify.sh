#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(awk '/^version = / {print $3;exit}' game.project)
file="dist/Pilgrims-$version.apk"
dir="${ANDROID_HOME:-$HOME/Library/Android/sdk}/build-tools/${ANDROID_BUILD_TOOLS:-36.0.0}"
if [ -x .tools/jdk/Contents/Home/bin/java ]; then
    export JAVA_HOME="$PWD/.tools/jdk/Contents/Home"
    export PATH="$JAVA_HOME/bin:$PATH"
fi
(cd dist && shasum -c "Pilgrims-$version.apk.sha256")
"$dir/apksigner" verify --verbose --print-certs "$file" | sed -n "1,10p"
# Android reads CATEGORY_GAME (0) and the Android 7 fallback only on <application>.
"$dir/aapt" dump xmltree "$file" AndroidManifest.xml | awk '
    $1 == "E:" { app = ($2 == "application") }
    app && $2 ~ /^android:appCategory\(/ && $3 == "0x10)0x0" { game = 1 }
    app && $2 ~ /^android:isGame\(/ && $3 == "0x12)0xffffffff" { legacy = 1 }
    END {
        if (!game || !legacy) {
            print "Expected appCategory=game and isGame=true on <application>" > "/dev/stderr"
            exit 1
        }
    }'
"$dir/aapt" dump badging "$file" | grep -E "^(package:|uses-permission:|sdkVersion:|targetSdkVersion:|native-code:|application:|application-debuggable|application-isGame|launchable-activity:)"
if "$dir/aapt" dump badging "$file" | grep -E "android.permission.INTERNET|application-debuggable|android.permission.ACCESS_NETWORK_STATE"; then
    echo "Unexpected permission or debug flag" >&2
    exit 1
fi
