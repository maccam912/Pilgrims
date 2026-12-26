# Sourced by build.sh. A local signing identity for sideloads and upgrades.
# Back up both files together, separately from the repository.
key_dir="$HOME/.android/pilgrims"
PILGRIMS_KEYSTORE="$key_dir/pilgrims-release.jks"
PILGRIMS_KEYSTORE_PASS="$key_dir/store.pass"
PILGRIMS_KEY_ALIAS=pilgrims
if [ ! -f "$PILGRIMS_KEYSTORE" ] && [ ! -f "$PILGRIMS_KEYSTORE_PASS" ]; then
    (
        umask 077
        set -C
        mkdir -p "$key_dir"
        openssl rand -hex 28 > "$PILGRIMS_KEYSTORE_PASS"
        keytool -genkeypair -alias "$PILGRIMS_KEY_ALIAS" -keystore "$PILGRIMS_KEYSTORE" \
            -storetype PKCS12 -keyalg RSA -keysize 3072 -validity 12000 \
            -storepass:file "$PILGRIMS_KEYSTORE_PASS" -keypass:file "$PILGRIMS_KEYSTORE_PASS" \
            -dname "CN=Pilgrims Android"
    )
fi
if [ ! -f "$PILGRIMS_KEYSTORE" ] || [ ! -f "$PILGRIMS_KEYSTORE_PASS" ]; then
    echo "Restore both signing files in $key_dir or provide a different keystore." >&2
    exit 1
fi
