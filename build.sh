#!/usr/bin/env bash
#
# Builds a signed release APK of Hacker's Keyboard.
#
# The keystore password is asked for on the terminal. It is handed to keytool and
# apksigner through the environment of this script only: it is never written to
# disk, never put on a command line, and never passed to Gradle.
#
# Usage: ./build.sh [options]
#
#   -k, --keystore FILE   keystore to sign with
#                         (default: $HK_KEYSTORE, or
#                         ~/Documents/state-of-the-art_release.keystore)
#   -a, --alias NAME      key alias (default: $HK_KEY_ALIAS, or the only key in the keystore)
#   -o, --output DIR      where to put the APK (default: build/release)
#   -i, --install         install the APK on the device connected with adb
#       --no-clean        incremental build instead of a clean one
#   -h, --help            show this help
#
# Environment:
#   ANDROID_HOME          Android SDK (default: /opt/android/sdk)
#   HK_KEYSTORE_PASSWORD  keystore password, for unattended builds; skips the question
#   HK_KEY_PASSWORD       key password, if it differs from the keystore password

set -euo pipefail

DEFAULT_KEYSTORE="$HOME/Documents/state-of-the-art_release.keystore"
DEFAULT_SDK="/opt/android/sdk"

cd "$(dirname "${BASH_SOURCE[0]}")"
PROJECT_DIR="$PWD"

KEYSTORE="${HK_KEYSTORE:-$DEFAULT_KEYSTORE}"
KEY_ALIAS="${HK_KEY_ALIAS:-}"
OUTPUT_DIR="$PROJECT_DIR/build/release"
INSTALL=0
CLEAN=1

die() {
    echo "build.sh: $*" >&2
    exit 1
}

usage() {
    # The comment block at the top of this file, without the leading "# ".
    sed -n '3,/^$/{ /^#/!d; s/^# \{0,1\}//; p; }' "${BASH_SOURCE[0]}"
}

while [ $# -gt 0 ]; do
    case "$1" in
        -k|--keystore) [ $# -ge 2 ] || die "$1 needs a file name"; KEYSTORE="$2"; shift 2 ;;
        -a|--alias)    [ $# -ge 2 ] || die "$1 needs a key alias"; KEY_ALIAS="$2"; shift 2 ;;
        -o|--output)   [ $# -ge 2 ] || die "$1 needs a directory"; OUTPUT_DIR="$2"; shift 2 ;;
        -i|--install)  INSTALL=1; shift ;;
        --no-clean)    CLEAN=0; shift ;;
        -h|--help)     usage; exit 0 ;;
        *)             usage >&2; die "unknown option: $1" ;;
    esac
done

# --- Tools -------------------------------------------------------------------

export ANDROID_HOME="${ANDROID_HOME:-$DEFAULT_SDK}"
[ -d "$ANDROID_HOME" ] || die "Android SDK not found in $ANDROID_HOME (set ANDROID_HOME)"

command -v java >/dev/null || die "java not found"
command -v keytool >/dev/null || die "keytool not found (it comes with the JDK)"

# Newest installed build-tools that has both tools.
BUILD_TOOLS=""
while IFS= read -r dir; do
    if [ -x "$dir/apksigner" ] && [ -x "$dir/zipalign" ]; then
        BUILD_TOOLS="$dir"
        break
    fi
done < <(find "$ANDROID_HOME/build-tools" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -rV)
[ -n "$BUILD_TOOLS" ] || die "no build-tools with apksigner and zipalign in $ANDROID_HOME/build-tools"

[ -f "$KEYSTORE" ] || die "keystore not found: $KEYSTORE"
case "$KEYSTORE" in /*) ;; *) KEYSTORE="$PWD/$KEYSTORE" ;; esac

# --- Keystore password ---------------------------------------------------------

# The passwords live in exported variables so that keytool and apksigner can read
# them with their ":env" / "env:" options. They are removed again on exit.
cleanup() {
    unset HK_SIGN_STORE_PASS HK_SIGN_KEY_PASS
}
trap cleanup EXIT

keystore_opens() {
    keytool -list -keystore "$KEYSTORE" -storepass:env HK_SIGN_STORE_PASS >/dev/null 2>&1
}

if [ -n "${HK_KEYSTORE_PASSWORD:-}" ]; then
    export HK_SIGN_STORE_PASS="$HK_KEYSTORE_PASSWORD"
    keystore_opens || die "HK_KEYSTORE_PASSWORD doesn't open $KEYSTORE"
else
    attempts=3
    while :; do
        IFS= read -r -s -p "Password for keystore $KEYSTORE: " HK_SIGN_STORE_PASS \
            || die "no password given"
        echo >&2
        export HK_SIGN_STORE_PASS
        if [ -n "$HK_SIGN_STORE_PASS" ] && keystore_opens; then
            break
        fi
        attempts=$((attempts - 1))
        [ "$attempts" -gt 0 ] || die "wrong keystore password"
        echo "That password doesn't open the keystore, try again." >&2
    done
fi

# --- Key alias and key password ------------------------------------------------

if [ -z "$KEY_ALIAS" ]; then
    aliases="$(keytool -list -v -keystore "$KEYSTORE" -storepass:env HK_SIGN_STORE_PASS 2>/dev/null \
        | sed -n 's/^Alias name: //p')"
    count="$(printf '%s\n' "$aliases" | grep -c . || true)"
    case "$count" in
        1) KEY_ALIAS="$aliases" ;;
        0) die "no keys in $KEYSTORE" ;;
        *) die "$KEYSTORE has several keys, choose one with --alias: $(echo $aliases)" ;;
    esac
fi

# Making a certificate request needs the private key, so it tells whether the key
# password is right without changing anything.
key_opens() {
    keytool -certreq -alias "$KEY_ALIAS" -keystore "$KEYSTORE" \
        -storepass:env HK_SIGN_STORE_PASS -keypass:env HK_SIGN_KEY_PASS >/dev/null 2>&1
}

export HK_SIGN_KEY_PASS="${HK_KEY_PASSWORD:-$HK_SIGN_STORE_PASS}"
if ! key_opens; then
    keytool -list -alias "$KEY_ALIAS" -keystore "$KEYSTORE" \
        -storepass:env HK_SIGN_STORE_PASS >/dev/null 2>&1 \
        || die "no key '$KEY_ALIAS' in $KEYSTORE"
    [ -z "${HK_KEY_PASSWORD:-}" ] || die "HK_KEY_PASSWORD is wrong for key '$KEY_ALIAS'"
    IFS= read -r -s -p "Password for key '$KEY_ALIAS': " HK_SIGN_KEY_PASS || die "no password given"
    echo >&2
    export HK_SIGN_KEY_PASS
    key_opens || die "wrong password for key '$KEY_ALIAS'"
fi

# --- Build ---------------------------------------------------------------------

echo "Building the release APK..."
gradle_tasks=(":app:assembleRelease")
[ "$CLEAN" -eq 0 ] || gradle_tasks=("clean" "${gradle_tasks[@]}")

# Gradle makes an unsigned APK. Keep the signing settings and passwords away from it.
env -u HK_SIGN_STORE_PASS -u HK_SIGN_KEY_PASS \
    -u HK_KEYSTORE_FILE -u HK_KEYSTORE_PASSWORD -u HK_KEY_PASSWORD -u HK_KEY_ALIAS \
    ./gradlew --console=plain -q "${gradle_tasks[@]}"

UNSIGNED="$PROJECT_DIR/app/build/outputs/apk/release/app-release-unsigned.apk"
[ -f "$UNSIGNED" ] || die "the build didn't produce $UNSIGNED"

# --- Align and sign ------------------------------------------------------------

version="$("$BUILD_TOOLS/aapt2" dump badging "$UNSIGNED" 2>/dev/null \
    | sed -n "s/^package:.* versionName='\([^']*\)'.*/\1/p")"
[ -n "$version" ] || version="release"

mkdir -p "$OUTPUT_DIR"
ALIGNED="$(mktemp "${TMPDIR:-/tmp}/hackerskeyboard-aligned.XXXXXX.apk")"
trap 'rm -f "$ALIGNED"; cleanup' EXIT
APK="$OUTPUT_DIR/hackerskeyboard-$version.apk"

# 4 byte alignment for resources, 16 KB pages for uncompressed native libraries.
"$BUILD_TOOLS/zipalign" -f -P 16 4 "$UNSIGNED" "$ALIGNED"

"$BUILD_TOOLS/apksigner" sign \
    --ks "$KEYSTORE" --ks-key-alias "$KEY_ALIAS" \
    --ks-pass env:HK_SIGN_STORE_PASS --key-pass env:HK_SIGN_KEY_PASS \
    --out "$APK" "$ALIGNED"
rm -f "$APK.idsig"

"$BUILD_TOOLS/zipalign" -c -P 16 4 "$APK" || die "the signed APK is not aligned"
certs="$("$BUILD_TOOLS/apksigner" verify --print-certs "$APK")" \
    || die "the signature of $APK doesn't verify"

echo
echo "Signed APK: $APK"
echo "Version:    $version, $(du -h "$APK" | cut -f1)"
echo "Key:        $KEY_ALIAS"
# The line starts with "Signer #1" or "V3.0 Signer:", depending on the apksigner version.
printf '%s\n' "$certs" | sed -n 's/^.*certificate SHA-256 digest: /SHA-256:    /p' | head -n 1

if [ "$INSTALL" -eq 1 ]; then
    echo
    echo "Installing on the connected device..."
    "$ANDROID_HOME/platform-tools/adb" install -r "$APK"
fi
