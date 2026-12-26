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
"$dir/aapt" dump badging "$file" | grep -E "^(package:|uses-permission:|sdkVersion:|targetSdkVersion:|native-code:|application:|application-debuggable)"
if "$dir/aapt" dump badging "$file" | grep -E "android.permission.INTERNET|application-debuggable|android.permission.ACCESS_NETWORK_STATE"; then
    echo "Unexpected permission or debug flag" >&2
    exit 1
fi
