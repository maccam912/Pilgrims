#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
bob=${BOB:-.tools/bob.jar}
if [ ! -f "$bob" ]; then
    mkdir -p .tools
    curl --retry 3 -fsSL 'https://d.defold.com/archive/6e41e89fcfe6b560631b4387edbe3740c398f73c/bob/bob.jar' -o .tools/bob.tmp
    echo '360254ced485cd1ed35c56143acefc3954ee3753745e110699643c9fc9cdf7c9  .tools/bob.tmp' | shasum -a 256 -c -
    mv .tools/bob.tmp "$bob"
fi
if [ -x .tools/jdk/Contents/Home/bin/java ]; then
    export JAVA_HOME="$PWD/.tools/jdk/Contents/Home"
    export PATH="$JAVA_HOME/bin:$PATH"
fi
build_game() {
    # Bob logs its full jarsigner command, including both keystore passwords.
    # Drop the entire line so quoting or spaces cannot defeat redaction.
    java -Xmx4g -jar "$bob" --max-cpu-threads 6 --bundle-output dist "$@" resolve build bundle 2>&1 |
        sed -E '/-(storepass|keypass|ks-pass|key-pass)([=[:space:]]|$)/d'
}
case "${1:-android}" in
    android|debug)
        variant=release
        if [ "${1:-}" = debug ]; then variant=debug; fi
        set -- --platform arm64-android --variant "$variant" --bundle-format apk
        if [ "$variant" = release ]; then
            if [ -z "${PILGRIMS_KEYSTORE:-}" ]; then
                . tools/signing.sh
            fi
            set -- "$@" --keystore "$PILGRIMS_KEYSTORE" --keystore-pass "$PILGRIMS_KEYSTORE_PASS" --keystore-alias "$PILGRIMS_KEY_ALIAS"
        else
            set -- "$@" --settings "${PILGRIMS_DEBUG_SETTINGS:-tools/debug.project}"
        fi
        build_game "$@"
        if [ "$variant" = release ]; then
            version=$(awk '/^version = / {print $3;exit}' game.project)
            cp dist/Pilgrims/Pilgrims.apk "dist/Pilgrims-${version}.apk"
            (cd dist && shasum -a 256 "Pilgrims-${version}.apk" > "Pilgrims-${version}.apk.sha256")
        fi
        ;;
    mac)
        build_game --platform arm64-macos --variant debug
        ;;
    check)
        java -Xmx4g -jar "$bob" --max-cpu-threads 6 build
        ;;
    *) echo "Usage: tools/build.sh [android|debug|mac|check]" >&2; exit 1;;
esac
