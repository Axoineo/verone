#!/usr/bin/env bash
# M1-01: download the Android 15 test images and build a local test image with
# Google apps (as in Phase 0, test T-09 / assumption A-04).
#
# Nothing is uploaded or published; the images stay on this machine and are used only
# for throwaway test phones (docs/phases/m1.md).
set -euo pipefail

M1_DIR="${M1_DIR:-$HOME/.local/share/verone-m1}"
BASE="redroid/redroid@sha256:81889852444606824d33eb0232fa5813bce3f0993afe871785120af0d7c991ad"
HELPER="alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf"
GAPPS_URL="https://github.com/s1204IT/MindTheGappsBuilder/releases/download/20250330/MindTheGapps-15.0.0-x86_64-20250330.zip"
GAPPS_SHA256="3a1c6b93489183f84da1907765eec16d303c5c54f506c2e8cd167e22e0eae1e2"
TAG="verone-m1/gapps15:test"

step() { printf '\n== %s\n' "$*"; }

step "Android 15 image (842 MiB download)"
docker pull -q "$BASE"
step "helper image"
docker pull -q "$HELPER"

step "Google apps package (198 MiB)"
mkdir -p "$M1_DIR/dl" "$M1_DIR/build"
ZIP="$M1_DIR/dl/MindTheGapps-15.0.0-x86_64-20250330.zip"
if [ ! -f "$ZIP" ] || [ "$(sha256sum "$ZIP" | cut -d' ' -f1)" != "$GAPPS_SHA256" ]; then
  # -C - resumes a partial download; the checksum below catches a bad result.
  curl -fsSL -C - --retry 5 --retry-all-errors -o "$ZIP" "$GAPPS_URL"
fi
echo "sha256 expected $GAPPS_SHA256"
echo "sha256 actual   $(sha256sum "$ZIP" | cut -d' ' -f1)"
[ "$(sha256sum "$ZIP" | cut -d' ' -f1)" = "$GAPPS_SHA256" ] || { echo "checksum mismatch"; exit 1; }

step "local test image $TAG"
rm -rf "$M1_DIR/build/mindthegapps"
mkdir -p "$M1_DIR/build/mindthegapps"
bsdtar -xf "$ZIP" -C "$M1_DIR/build/mindthegapps" system
echo "extracted: $(du -sh "$M1_DIR/build/mindthegapps" | cut -f1), $(find "$M1_DIR/build/mindthegapps" -name '*.apk' | wc -l) apk files"
# The base image's own entrypoint, unchanged, plus the setup wizard switched off (A-15).
# Android 15's entrypoint is ["/init","qemu=1","androidboot.hardware=redroid"]; it is read
# from the image rather than written here, so nothing else changes.
ENTRYPOINT=$(docker image inspect -f '{{json .Config.Entrypoint}}' "$BASE" | jq -c '. + ["ro.setupwizard.mode=DISABLED"]')
echo "entrypoint: $ENTRYPOINT"
cat > "$M1_DIR/build/Dockerfile" <<DOCKERFILE
FROM $BASE
COPY mindthegapps /
ENTRYPOINT $ENTRYPOINT
DOCKERFILE
SECONDS=0
docker build -q -t "$TAG" "$M1_DIR/build"
echo "build took ${SECONDS}s"

step "result"
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep -E "redroid|verone-m1|alpine"
df -h / | tail -1
