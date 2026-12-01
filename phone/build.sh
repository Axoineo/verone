#!/usr/bin/env bash
# Builds Verone Phone on the build machine (M2-03). Run with nohup; logs to ~/m2-03.log.
# Expects the LineageOS tree from tests/m2/sync-lineage-redroid.sh in ~/lineage and this
# folder (phone/) copied to ~/verone-phone.
set -uo pipefail
TREE="$HOME/lineage"
HERE="$HOME/verone-phone"
# VARIANT=userdebug (test build, default) or user (release build, signed with Verone's own
# keys from vendor/lineage-priv/keys, which never leave the build machine; M3-05).
VARIANT="${VARIANT:-userdebug}"
OUT_TAR="$HOME/verone-phone-lineage-23.2.tar.lz4"
[ "$VARIANT" = user ] && OUT_TAR="$HOME/verone-phone-lineage-23.2-user.tar.lz4"
stamp() { echo "[$(date -u +%H:%M:%S)] $*"; }
. "$HOME/.profile"

stamp "device files"
rm -rf "$TREE/device/verone" && cp -r "$HERE/device/verone" "$TREE/device/verone"

stamp "ported patches (redroid's patches that do not apply to LineageOS as they are)"
cd "$HERE/patches/lineage-23.2" || exit 1
while read -r patch; do
  project=$(dirname "$patch")
  # Already applied if the project's recent history has a commit with the patch's title.
  # (A reverse check fails once a later patch changes the same lines.)
  subject=$(sed -n 's/^Subject: \[PATCH[^]]*\] //p' "$HERE/patches/lineage-23.2/$patch" | head -1)
  if git -C "$TREE/$project" log -20 --format=%s | grep -Fx -- "$subject" >/dev/null; then
    echo "already applied  $patch"
  elif git -C "$TREE/$project" am -q --3way "$HERE/patches/lineage-23.2/$patch"; then
    echo "applied          $patch"
  else
    git -C "$TREE/$project" am --abort >/dev/null 2>&1
    stamp "BUILD-FAILED: patch does not apply: $patch"; exit 1
  fi
done < <(find . -name '*.patch' | sed 's|^\./||' | sort)

stamp "binary fixes"
# redroid's prebuilt gralloc.gbm.so reports the wrong YV12 row pitch: video in apps shows
# green stripes (redroid-doc #942). Idempotent; refuses any other file.
python3 -I "$HERE/fix-gralloc-gbm-yv12.py" "$TREE/device/redroid-prebuilts/prebuilts/x86_64/lib/hw/gralloc.gbm.so" ||
  { stamp "BUILD-FAILED: gralloc fix"; exit 1; }

cd "$TREE"
# Android's build scripts use unset variables on purpose.
set +u
. build/envsetup.sh
# LineageOS keeps its Android release name in vendor/lineage/vars/aosp_target_release
# (bp4a for LineageOS 23.2); breakfast uses it the same way.
source vendor/lineage/vars/aosp_target_release
# Test builds stay debuggable with adb open on the container network, so Verone's window
# (scrcpy) and developer tools can connect. LineageOS otherwise sets ro.debuggable=0 and
# ro.adb.secure=1 on userdebug. Releases need protected adb (M4).
if [ "$VARIANT" = user ]; then
  [ -f "$TREE/vendor/lineage-priv/keys/keys.mk" ] || { stamp "BUILD-FAILED: no release keys"; exit 1; }
else
  export WITH_ADB_INSECURE=true
fi
lunch "lineage_verone_x86_64-$aosp_target_release-$VARIANT" || { stamp "BUILD-FAILED: lunch"; exit 1; }
stamp "variant $VARIANT"
SECONDS=0
stamp "build started on $(nproc) cores"
# -k: keep building past a failure, so one run shows every error.
m -k -j"$(nproc)" || { stamp "BUILD-FAILED: m after $((SECONDS / 60)) min"; exit 1; }
stamp "build took $((SECONDS / 60)) min"

stamp "packaging the container file system"
P="$(get_build_var PRODUCT_OUT)"; [ "${P#/}" = "$P" ] && P="$TREE/$P"   # follows PRODUCT_DEVICE
cd "$P" || exit 1
mkdir -p system vendor
sudo mount -o ro,loop system.img system && sudo mount -o ro,loop vendor.img vendor || { stamp "BUILD-FAILED: mount"; exit 1; }
sudo tar --xattrs -c vendor -C system --exclude="./vendor" . | lz4 -1 -q > "$OUT_TAR"
sudo umount system vendor
stamp "image file $(du -h "$OUT_TAR" | cut -f1): $OUT_TAR"
stamp "ccache: $(ccache -s | grep -E "Hits|Cache size" | tr -s " " | tr "\n" ";")"
stamp "disk: $(df -h / | awk 'NR==2 {print $3 " used, " $4 " free"}')"
stamp "BUILD-DONE"
