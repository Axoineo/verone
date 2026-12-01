#!/usr/bin/env bash
# M3-03 on the owner's laptop: ARM translation for Verone Phone (D-025).
#
#   tests/m3/arm-layer.sh SDK_ZIP [BASE_IMAGE]
#
# 1. Checks Google's emulator image against the SHA-1 Google publishes in its repository
#    index (sys-img2-*.xml) for x86_64-35-ext15_r01.zip.
# 2. Extracts the translator (82 files of Google's ndk_translation) in a throwaway Alpine
#    container with fogelmanjg/redroid-ndk-translation's tools/extract.py (Apache-2.0),
#    which reads only that file. Alpine installs erofs-utils, unzip and python3.
# 3. Checks libndk_translation.so against the build that tool lists as working.
# 4. Builds verone-phone:16-user-gapps-arm: BASE_IMAGE plus the files and the native
#    bridge settings in /vendor/build.prop.
# Nothing leaves the laptop; the image itself is deleted by the caller afterwards.
set -euo pipefail
ZIP="${1:?SDK_ZIP}"; BASE="${2:-verone-phone:16-user-gapps}"
SHA1="${SHA1:-47bd387a6865762f7ae051365a70a3dc1eea2fdb}"     # Google's index (default: x86_64-35-ext15_r01.zip)
NDK_SHA256="${NDK_SHA256-504b0c8a763f450522f07a1c180116cd500bf46fe59c8785c18349399a264a5d}"  # libndk_translation.so, catalog id ndk-api35-fa529513 (MD5 prefix): works
HELPER="alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf"
W="$HOME/verone-m3/arm-layer"; TAG="verone-phone:16-user-gapps-arm"
here="$(cd "$(dirname "$0")" && pwd)"

echo "checking the image against Google's checksum ..."
[ "$(sha1sum "$ZIP" | cut -d' ' -f1)" = "$SHA1" ] || { echo "SHA-1 mismatch"; exit 1; }
rm -rf "$W" && mkdir -p "$W/out" "$W/tool"
# The script the owner's agent read on 2026-12-01 is kept in the repository (tests/m3/vendor/).
cp "$here/vendor/ndk-extract.py" "$W/tool/extract.py"
docker run --rm -v "$(realpath "$ZIP"):/in/sdk.zip:ro" -v "$W/out:/out" -v "$W/tool:/tool:ro" \
  -e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)" "$HELPER" \
  sh -c 'apk add --no-cache -q erofs-utils unzip python3 && python3 -I /tool/extract.py'
lib="$W/out/system/lib64/libndk_translation.so"
sum=$(sha256sum "$lib" | cut -d' ' -f1); size=$(stat -c %s "$lib")
echo "libndk_translation.so: $sum ($size bytes)"
if [ -n "$NDK_SHA256" ]; then
  [ "$sum" = "$NDK_SHA256" ] || { echo "not the known working build"; exit 1; }
else
  echo "no catalog entry for this build: trusted through Google's checksum of the image only"
fi
echo "$(jq '.archivos | length' "$W/out/package.json") files extracted"

docker create --name arm-layer-tmp "$BASE" >/dev/null
docker cp arm-layer-tmp:/vendor/build.prop "$W/vendor.build.prop"; docker rm arm-layer-tmp >/dev/null
mkdir -p "$W/ctx/vendor" && cp -r "$W/out/system" "$W/ctx/"
{ cat "$W/vendor.build.prop"; printf '\n# Verone M3-03: ARM translation (Google ndk_translation, fetched on this computer, D-025)\n'
  printf 'ro.dalvik.vm.native.bridge=libndk_translation.so\nro.dalvik.vm.isa.arm64=x86_64\nro.enable.native.bridge.exec=1\n'
} > "$W/ctx/vendor/build.prop"
printf 'FROM %s\nCOPY system /system\nCOPY vendor/build.prop /vendor/build.prop\n' "$BASE" > "$W/ctx/Dockerfile"
docker build -q -t "$TAG" "$W/ctx" >/dev/null
echo "built $TAG"
