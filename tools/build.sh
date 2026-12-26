#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
bob=${BOB:-.tools/bob.jar}
if [ ! -f "$bob" ]; then
    mkdir -p .tools
    curl -fL 'https://d.defold.com/archive/6e41e89fcfe6b560631b4387edbe3740c398f73c/bob/bob.jar' -o .tools/bob.tmp
    mv .tools/bob.tmp "$bob"
fi
if [ -x .tools/jdk/Contents/Home/bin/java ]; then
    export JAVA_HOME="$PWD/.tools/jdk/Contents/Home"
    export PATH="$JAVA_HOME/bin:$PATH"
fi
build_game() {
    java -Xmx4g -jar "$bob" --max-cpu-threads 6 --bundle-output dist "$@" resolve build bundle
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
