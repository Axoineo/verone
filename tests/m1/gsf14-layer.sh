#!/usr/bin/env bash
# M1-03 workaround: the Android 15 Google apps package pairs Google Play services
# 22.21.16 (2022) with an Android 15 Services Framework that no longer offers the
# provider com.google.android.gsf.gservices, so Play services crashes in a loop.
# This builds a test image that uses the Services Framework from the Android 14
# package of Phase 0 (same Play services file), for throwaway test phones only.
set -euo pipefail
M1_DIR="${M1_DIR:-$HOME/.local/share/verone-m1}"
ZIP14="${ZIP14:-$HOME/.local/share/verone-phase0/gapps/dl/mindthegapps.zip}"
MD5_14="a827a84ccb0cf5914756e8561257ed13"   # MindTheGapps-14.0.0-x86_64-20240226 (A-04)
FROM="verone-m1/gapps15:test"
TAG="verone-m1/gapps15-gsf14:test"
[ "$(md5sum "$ZIP14" | cut -d' ' -f1)" = "$MD5_14" ] || { echo "checksum mismatch: $ZIP14"; exit 1; }
B="$M1_DIR/build-gsf14"
rm -rf "$B"; mkdir -p "$B"
bsdtar -xf "$ZIP14" -C "$B" system/system_ext/priv-app/GoogleServicesFramework
printf 'FROM %s\nCOPY system /system\n' "$FROM" > "$B/Dockerfile"
docker build -q -t "$TAG" "$B"
echo "built $TAG"
