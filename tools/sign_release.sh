#!/bin/bash
# sign_release.sh IN OUT: puts the maker's own key on an .apk or .aab that was already built and tested, and changes nothing else.
# The key comes from the environment and is never written to the log, the project or a command line:
#   RELEASE_KEYSTORE (a file), RELEASE_KEYSTORE_USER, RELEASE_KEYSTORE_PASSWORD
set -euo pipefail
in=$1; out=$2
: "${RELEASE_KEYSTORE:?no keystore}" "${RELEASE_KEYSTORE_USER:?no key name}" "${RELEASE_KEYSTORE_PASSWORD:?no password}"
here=$(cd "$(dirname "$0")" && pwd)
# a key everybody has protects nobody
print=$(keytool -list -v -keystore "$RELEASE_KEYSTORE" -alias "$RELEASE_KEYSTORE_USER" -storepass:env RELEASE_KEYSTORE_PASSWORD 2>/dev/null) ||
  { echo "the keystore does not open with this name and password"; exit 1; }
if grep -qi "CN=Android Debug" <<< "$print"; then echo "this is a debug key: refused"; exit 1; fi
cert=$(grep -m1 -oE "SHA256: [0-9A-F:]+" <<< "$print" | cut -d' ' -f2 | tr -d : | tr A-F a-f)
case $in in
  *.apk)
    signer=${APKSIGNER:-$(ls "$ANDROID_HOME"/build-tools/*/apksigner | sort -V | tail -1)}
    "$signer" sign --ks "$RELEASE_KEYSTORE" --ks-key-alias "$RELEASE_KEYSTORE_USER" --ks-pass env:RELEASE_KEYSTORE_PASSWORD \
      --v1-signing-enabled false --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false --out "$out" "$in" ;;
  *.aab)
    cp "$in" "$out"
    zip -qd "$out" "META-INF/*.SF" "META-INF/*.RSA" "META-INF/*.EC" "META-INF/MANIFEST.MF" > /dev/null || true
    jarsigner -keystore "$RELEASE_KEYSTORE" -storepass:env RELEASE_KEYSTORE_PASSWORD -sigalg SHA256withRSA -digestalg SHA-256 "$out" "$RELEASE_KEYSTORE_USER" > /dev/null ||
      { echo "signing the bundle failed"; exit 1; } ;;
  *) echo "neither .apk nor .aab: $in"; exit 1 ;;
esac
python3 "$here/check_release.py" same "$in" "$out"
echo "$cert"
