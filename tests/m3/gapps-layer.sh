#!/usr/bin/env bash
# M3-02: a local test image = Verone Phone + Google's apps, built on the owner's laptop.
# Nothing here is shipped or committed: the Google apps come from the package the owner
# approved, checked first (signatures, tests/m3/apk-certs.py), and stay on this computer
# (D-008).
#
#   tests/m3/gapps-layer.sh ZIP [BASE_IMAGE]
#
# Builds TAG (default verone-phone:16-m3-gapps) from BASE_IMAGE (default verone-phone:16-m2).
# ENGINE=podman builds with Podman without root (M2-09), as Verone's first run will.
set -euo pipefail
ZIP="${1:?usage: gapps-layer.sh ZIP [BASE_IMAGE]}"
BASE="${2:-verone-phone:16-m2}"
TAG="${TAG:-verone-phone:16-m3-gapps}"
CT="${ENGINE:-docker}"
WANT_SHA256="d21584055dbb657dfe22feb115fa7f42f9ae6dd4249e42384f81620b1b99d1b5"
WORK="${M3_DIR:-$HOME/verone-m3}/layer-gapps"

[ "$(sha256sum "$ZIP" | cut -d' ' -f1)" = "$WANT_SHA256" ] || { echo "checksum mismatch"; exit 1; }
rm -rf "$WORK" && mkdir -p "$WORK/files"
bsdtar -xf "$ZIP" -C "$WORK/files" system
echo "extracted $(find "$WORK/files" -name '*.apk' | wc -l) apps"

# Refuse the package if any app's signature does not verify (overlays are signed with
# AOSP's public test key by MindTheGapps itself and are allowed).
bad=$(python3 -I "$(dirname "$0")/apk-certs.py" $(find "$WORK/files" -name '*.apk') |
      grep -vE '^ok \(v[23]\)|^NO v2/v3 SIGNATURE .*PrebuiltExchange3Google' || true)
[ -z "$bad" ] || { echo "signature check failed:"; echo "$bad"; exit 1; }

# One setup wizard (A-15, M3-04). With Google's apps, Google's setup wizard runs the first
# boot and shows LineageOS's own steps inside it (LineageOS's partner script). A phone with
# encrypted storage gets there by itself: its first screen starts before the storage is
# unlocked, when only Google's wizard (direct-boot aware) can start, and LineageOS's setup
# then switches its own start off. Verone Phone's storage is not encrypted, so LineageOS's
# setup (higher priority) starts first and switches on its own step manager; at the first
# LineageOS step Android asks which of the two step managers to use, and the wrong choice
# stops the setup in a crash loop. Android's component overrides switch both off by default.
mkdir -p "$WORK/files/system/etc/sysconfig"
cat > "$WORK/files/system/etc/sysconfig/verone-google-setup.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<!-- Verone: Google's setup wizard is the only one when Google's apps are added. -->
<config>
    <component-override package="org.lineageos.setupwizard">
        <component class=".SetupWizardActivity" enabled="false" />
        <component class=".wizardmanager.WizardManager" enabled="false" />
    </component-override>
</config>
XML

ENTRYPOINT=$($CT image inspect -f '{{json .Config.Entrypoint}}' "$BASE")
cat > "$WORK/Dockerfile" <<DOCKERFILE
FROM $BASE
COPY files/system /system
ENTRYPOINT $ENTRYPOINT
DOCKERFILE
$CT build -q -t "$TAG" "$WORK" >/dev/null
echo "built $TAG ($($CT image inspect -f '{{.Size}}' "$TAG" | numfmt --to=iec))"
