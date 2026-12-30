#!/bin/bash
# make_release.sh GAMES STORE OUT: takes the files that were built and tested, signs them with the key in the environment, asks
# of each what a player's file must be, and writes their sums. The rehearsal of every build runs this very script, with a key
# made for the occasion; the real release runs it with the maker's.
#   RELEASE_KEYSTORE_BASE64, RELEASE_KEYSTORE_USER, RELEASE_KEYSTORE_PASSWORD; CODE and NAME: the version
#   RELEASE_CERT_SHA256, if set: the key's fingerprint, so that no other key is taken by mistake
set -euo pipefail
games=$1; store=$2; out=$3; here=$(cd "$(dirname "$0")" && pwd)
: "${RELEASE_KEYSTORE_BASE64:?the secret RELEASE_KEYSTORE_BASE64 is not set: see docs/RELEASE_CHECKLIST.md}" "${CODE:?}" "${NAME:?}"
hidden=$(mktemp -d); trap 'rm -rf "$hidden"' EXIT; chmod 700 "$hidden"
base64 -d <<< "$RELEASE_KEYSTORE_BASE64" > "$hidden/k"; unset RELEASE_KEYSTORE_BASE64
export RELEASE_KEYSTORE=$hidden/k
mkdir -p "$out"
export BUNDLETOOL=$hidden/bundletool.jar
curl -fsSL --retry 5 -o "$BUNDLETOOL" https://github.com/google/bundletool/releases/download/1.18.1/bundletool-all-1.18.1.jar
echo "675786493983787ffa11550bdb7c0715679a44e1643f3ff980a529e9c822595c  $BUNDLETOOL" | sha256sum -c --quiet
apk=$out/forgotten-library-$NAME.apk; aab=$out/forgotten-library-$NAME.aab; exe=$out/forgotten-library-$NAME.exe
bash "$here/sign_release.sh" "$games"/*.apk "$apk" | tee "$hidden/said"; cert=$(tail -1 "$hidden/said")
bash "$here/sign_release.sh" "$store"/*.aab "$aab"
cp "$games"/*.exe "$exe"
if [ -n "${RELEASE_CERT_SHA256:-}" ]; then
  [ "$(tr -d ': ' <<< "$RELEASE_CERT_SHA256" | tr A-F a-f)" = "$cert" ] || { echo "FAIL this is not the key of RELEASE_CERT_SHA256"; exit 1; }
else echo "NOTE RELEASE_CERT_SHA256 is not set: nothing says that this is the same key as last time"; fi
echo "== apk"; python3 "$here/check_release.py" apk "$apk" --cert "$cert" --code "$CODE" --name "$NAME" --target 35 --abis arm64-v8a,armeabi-v7a
echo "== aab"; python3 "$here/check_release.py" aab "$aab" --cert "$cert" --code "$CODE" --name "$NAME" --target 36
echo "== exe"; python3 "$here/check_release.py" exe "$exe" --name "$NAME"
(cd "$out" && sha256sum forgotten-library-* | tee SHA256SUMS.txt; ls -l)
