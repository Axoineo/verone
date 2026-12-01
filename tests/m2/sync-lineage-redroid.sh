#!/usr/bin/env bash
# M2-02: on the build machine, download LineageOS 23.2 (Android 16) shallowly, add
# redroid's device files for Android 16, and apply redroid's android-16.0.0_r2 patches.
# Every patch result goes to ~/m2-02-patch-report.txt. Run with nohup; logs to ~/m2-02.log.
set -uo pipefail
TREE="$HOME/lineage"
BRANCH="lineage-23.2"
PATCH_TAG="android-16.0.0_r2"
REPORT="$HOME/m2-02-patch-report.txt"
. "$HOME/.profile"
stamp() { echo "[$(date -u +%H:%M:%S)] $*"; }

stamp "start; disk: $(df -h / | awk 'NR==2 {print $3 " used, " $4 " free"}')"
mkdir -p "$TREE" && cd "$TREE"
[ -d .repo ] || repo init -u https://github.com/LineageOS/android.git -b "$BRANCH" --git-lfs --depth=1 --no-clone-bundle || { stamp "REPO-INIT-FAILED"; exit 1; }

mkdir -p .repo/local_manifests
cat > .repo/local_manifests/redroid.xml <<'XML'
<?xml version="1.0" encoding="UTF-8"?>
<!-- redroid's components for Android 16 (based on remote-android/local_manifests 15.0.0) -->
<manifest>
    <remote name="redroid" fetch="https://github.com/remote-android/" revision="redroid-16.0.0" />
    <remove-project name="platform/prebuilts/bazel/darwin-x86_64" optional="true" />
    <remove-project name="platform/prebuilts/clang/host/darwin-x86" optional="true" />
    <remove-project name="platform/prebuilts/go/darwin-x86" optional="true" />
    <project path="device/redroid" name="device_redroid" groups="redroid" remote="redroid" />
    <project path="device/redroid-prebuilts" name="device_redroid-prebuilts" groups="redroid" remote="redroid" revision="master" clone-depth="1" />
    <project path="hardware/redroid/c2" name="redroid-c2" groups="redroid" remote="redroid" revision="master" />
    <project path="hardware/redroid/omx" name="redroid-omx" groups="redroid" remote="redroid" revision="master" />
    <project path="vendor/redroid" name="vendor_redroid" groups="redroid" remote="redroid" revision="master" />
</manifest>
XML

# Google's AOSP server answers "429 too many requests" to 16 parallel fetches (seen on
# 2026-11-29), so fetch 2 at a time, retry failed fetches, and only go on after a
# sync that really succeeded. -d resets every project to the manifest, which also
# removes patches applied by an earlier run, so the patch step below starts clean.
SECONDS=0
synced=no
for attempt in 1 2 3 4 5; do
  if repo sync -c -d -j2 --no-tags --no-clone-bundle --optimized-fetch --force-sync --retry-fetches=5; then
    synced=yes; break
  fi
  stamp "sync attempt $attempt failed; waiting 2 minutes before retrying"
  sleep 120
done
stamp "sync took $((SECONDS / 60)) min; disk: $(df -h / | awk 'NR==2 {print $3 " used, " $4 " free"}')"
[ "$synced" = yes ] || { stamp "SYNC-FAILED"; exit 1; }

[ -d "$HOME/redroid-patches" ] || git clone -q --depth=1 https://github.com/remote-android/redroid-patches.git "$HOME/redroid-patches"
P="$HOME/redroid-patches/$PATCH_TAG"
: > "$REPORT"
ok=0; bad=0
while read -r project; do
  for patch in "$P/$project"/*.patch; do
    name="$project/$(basename "$patch")"
    if git -C "$TREE/$project" am -q --3way "$patch" >/dev/null 2>&1; then
      echo "applied  $name" >> "$REPORT"; ok=$((ok + 1))
    else
      git -C "$TREE/$project" am --abort >/dev/null 2>&1
      echo "FAILED   $name" >> "$REPORT"; bad=$((bad + 1))
    fi
  done
done < <(cd "$P" && find . -name '*.patch' -printf '%h\n' | sed 's|^\./||' | sort -u)
stamp "patches: $ok applied, $bad failed (see $REPORT)"
stamp "SYNC-DONE"
