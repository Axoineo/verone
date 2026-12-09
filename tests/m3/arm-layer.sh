#!/usr/bin/env bash
# M3-03 on the owner's laptop: ARM translation for Verone Phone (D-025).
#
#   tests/m3/arm-layer.sh SDK_ZIP [BASE_IMAGE]
#
# 1. Checks Google's emulator image against the SHA-1 Google publishes in its repository
#    index (sys-img2-*.xml). Default: x86_64-36.1_r04.zip (Google APIs, Android 16 QPR2),
#    the only translator that matches Verone Phone's bionic (A-32: the Android 15 and 16.0
#    ones read the thread record at the old offset and crash).
# 2. Extracts the translator (82 files of Google's ndk_translation) in a throwaway Alpine
#    container with fogelmanjg/redroid-ndk-translation's tools/extract.py (Apache-2.0,
#    unchanged) and Verone's file list for the 36.1 image (ndk-extract-qpr2.py); they read
#    only that file. Alpine installs erofs-utils, e2fsprogs-extra (debugfs: the 36.1 image's
#    system partition is ext4), unzip and python3.
# 3. Checks libndk_translation.so against the build tested on Verone Phone.
# 4. Builds TAG (default verone-phone:16-user-gapps-arm): BASE_IMAGE plus the files. Images
#    built since M3-04 already name the translator as the native bridge; for older ones the
#    settings are added to /vendor/build.prop.
# ENGINE=podman builds with Podman without root (M2-09), as Verone's first run will (the
# helper is named in full: Podman does not guess a registry for short names).
# Nothing leaves the laptop; the image itself is deleted by the caller afterwards.
set -euo pipefail
ZIP="${1:?SDK_ZIP}"; BASE="${2:-verone-phone:16-user-gapps}"
SHA1="${SHA1:-15261872d5f0ae4b5728faefd0380d51b61a5b23}"     # Google's index: x86_64-36.1_r04.zip (google_apis)
NDK_SHA256="${NDK_SHA256-af88b2c19b7d645c448e1a8808adc34a5df2f6950c75da39252253ea61c8e0d5}"  # libndk_translation.so of that image: runs ARM apps on Verone Phone (A-32)
HELPER="docker.io/library/alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf"
W="$HOME/verone-m3/arm-layer"; TAG="${TAG:-verone-phone:16-user-gapps-arm}"
CT="${ENGINE:-docker}"
# With rootful Docker the extractor's files belong to the container's root and are handed
# back; without root (Podman), the container's root already is this user.
owner_env=(-e HOST_UID="$(id -u)" -e HOST_GID="$(id -g)")
[ "$CT" = podman ] && owner_env=()
here="$(cd "$(dirname "$0")" && pwd)"

echo "checking the image against Google's checksum ..."
[ "$(sha1sum "$ZIP" | cut -d' ' -f1)" = "$SHA1" ] || { echo "SHA-1 mismatch"; exit 1; }
# A failed extraction leaves files owned by the container's root: hand them back first.
[ -d "$W" ] && [ "$CT" = docker ] && docker run --rm -v "$W:/w" "$HELPER" chown -R "$(id -u):$(id -g)" /w
rm -rf "$W" && mkdir -p "$W/out" "$W/tool"
# The script the owner's agent read on 2026-12-01 is kept in the repository (tests/m3/vendor/).
cp "$here/vendor/ndk-extract.py" "$W/tool/extract.py"
cp "$here/ndk-extract-qpr2.py" "$W/tool/qpr2.py"
$CT run --rm -v "$(realpath "$ZIP"):/in/sdk.zip:ro" -v "$W/out:/out" -v "$W/tool:/tool:ro" \
  "${owner_env[@]}" "$HELPER" \
  sh -c 'apk add --no-cache -q erofs-utils e2fsprogs-extra unzip python3 && python3 -I /tool/qpr2.py'
lib="$W/out/system/lib64/libndk_translation.so"
sum=$(sha256sum "$lib" | cut -d' ' -f1); size=$(stat -c %s "$lib")
echo "libndk_translation.so: $sum ($size bytes)"
if [ -n "$NDK_SHA256" ]; then
  [ "$sum" = "$NDK_SHA256" ] || { echo "not the known working build"; exit 1; }
else
  echo "no catalog entry for this build: trusted through Google's checksum of the image only"
fi
echo "$(jq '.archivos | length' "$W/out/package.json") files extracted"

$CT create --name arm-layer-tmp "$BASE" >/dev/null
$CT cp arm-layer-tmp:/vendor/build.prop "$W/vendor.build.prop"; $CT rm arm-layer-tmp >/dev/null
mkdir -p "$W/ctx" && cp -r "$W/out/system" "$W/ctx/"
if grep -qx 'ro.dalvik.vm.native.bridge=libndk_translation.so' "$W/vendor.build.prop"; then
  echo "the image already names the translator as its native bridge (M3-04): files only"
  printf 'FROM %s\nCOPY system /system\n' "$BASE" > "$W/ctx/Dockerfile"
else
  mkdir -p "$W/ctx/vendor"
  { cat "$W/vendor.build.prop"; printf '\n# Verone M3-03: ARM translation (Google ndk_translation, fetched on this computer, D-025)\n'
    printf 'ro.dalvik.vm.native.bridge=libndk_translation.so\nro.dalvik.vm.isa.arm64=x86_64\nro.enable.native.bridge.exec=1\n'
  } > "$W/ctx/vendor/build.prop"
  printf 'FROM %s\nCOPY system /system\nCOPY vendor/build.prop /vendor/build.prop\n' "$BASE" > "$W/ctx/Dockerfile"
fi
$CT build -q -t "$TAG" "$W/ctx" >/dev/null
echo "built $TAG"
