#!/usr/bin/env bash
# Creates Verone Phone's private release keys on the build machine (M3-05, M2-10) and the
# keys.mk and Android.bp that LineageOS's build reads from vendor/lineage-priv/keys
# (vendor/lineage/config/common.mk: "-include vendor/lineage-priv/keys/keys.mk"), so
# builds are signed inline.
#
# The keys are Verone's master keys: whoever has them can ship updates that Verone Phone
# accepts, and if they are lost, updates can no longer install over existing phones.
# They never go into Git. The owner keeps a backup (see docs/phases/m3.md, M3-05).
#
#   ~/verone-phone/make-release-keys.sh        (on the build machine)
#
# Safe to run again: existing keys are never replaced, missing ones are added, and keys.mk
# and Android.bp are written anew. It ends with the lines for phone/release-certs.txt
# (public fingerprints only).
set -euo pipefail
TREE="$HOME/lineage"
KEYS="$TREE/vendor/lineage-priv/keys"
SUBJECT='/C=IN/O=Verone/OU=Verone Phone/CN=Verone release'
# Android 16's certificate names (build/make/target/product/security) plus the ones
# LineageOS's signing setup expects (sepolicy's keys.conf needs testkey; testcert,
# cyngn-app and verity are in LineageOS's list). All are new Verone keys; none is AOSP's
# public test key. cts_uicc_2021 is for CTS only.
NAMES="releasekey platform shared media networkstack sdk_sandbox bluetooth nfc testkey testcert cyngn-app verity"

# M2-10: Android's system modules (APEXes) and the apps inside them. A module is signed
# twice: its container like an app, and its payload, a file-system image that apexd checks
# against the module's payload key at boot and before an update. Until 2026-12-09 both
# used the sample keys in Android's source, whose private halves are public.
#
# Container certificates: LineageOS's own list, PRODUCT_CERTIFICATE_OVERRIDES in its
# lineage-priv-template ("module:certificate module"), 4096-bit as in its keys.sh.
TEMPLATE="$TREE/lineage/scripts/lineage-priv-template/keys.mk"
# Payload keys: Android's build takes a module's key files (NAME.pem, NAME.avbpubkey) from
# the folder of the default certificate when they are there (ApexKeyDir in
# build/soong/android/config.go). These are the names of the apex_key modules that Verone
# Phone's modules use, found on 2026-12-09 by matching each module's apex_pubkey with the
# key files in the source; phone/check-image.sh reports any module this list misses. The
# CTS shim (com.android.apex.cts.shim) is a prebuilt that keeps Android's keys: apexd
# accepts a new shim only if its SHA-512 is listed in the shim on the image (apex_shim.cpp).
PAYLOAD="com.android.adbd com.android.adservices com.android.appsearch com.android.art
com.android.bt com.android.configinfrastructure com.android.conscrypt
com.android.crashrecovery com.android.devicelock com.android.extservices
com.android.hardware com.android.healthfitness com.android.i18n com.android.ipsec
com.android.media com.android.media.swcodec com.android.mediaprovider
com.android.neuralnetworks com.android.nfcservices com.android.ondevicepersonalization
com.android.os.statsd com.android.permission com.android.profiling com.android.resolv
com.android.rkpd com.android.runtime com.android.scheduling com.android.sdkext
com.android.telephonycore com.android.tethering com.android.tzdata com.android.uprobestats
com.android.uwb com.android.virt com.android.wifi"

[ -s "$TEMPLATE" ] || { echo "LineageOS's key template is missing: $TEMPLATE"; exit 1; }
OVERRIDES=$(grep -oE '^[[:space:]]+[A-Za-z0-9_.]+:[A-Za-z0-9_.]+\.certificate\.override' "$TEMPLATE" |
  tr -d ' \t')
CERTS=$(printf '%s\n' "$OVERRIDES" | cut -d: -f2 | sort -u)
[ -n "$CERTS" ] || { echo "no certificate overrides found in $TEMPLATE"; exit 1; }

mkdir -p "$KEYS" && chmod 700 "$TREE/vendor/lineage-priv" "$KEYS"
cd "$KEYS"
make_key() {  # make_key NAME BITS: key and certificate, made by Android's make_key
  # Existing keys are never replaced: phones signed with them must keep accepting updates.
  [ -e "$1.pk8" ] && return 0
  # make_key asks for a password once; an empty one keeps builds unattended. Its key size
  # is 2048 bits; LineageOS's keys.sh changes it the same way.
  echo "" | bash <(sed "s/2048/$2/" "$TREE/development/tools/make_key") "$1" "$SUBJECT" \
    >/dev/null 2>&1 || true
  [ -s "$1.pk8" ] && [ -s "$1.x509.pem" ] || { echo "failed to create $1"; exit 1; }
}
for n in $NAMES; do make_key "$n" 2048; done
for n in $CERTS; do make_key "$n" 4096; done
for n in $PAYLOAD; do
  [ -e "$n.pem" ] && continue
  # RSA 4096 in PKCS#1, like the sample keys in Android's source.
  openssl genrsa -traditional -out "$n.pem" 4096 2>/dev/null
  python3 "$TREE/external/avb/avbtool.py" extract_public_key --key "$n.pem" --output "$n.avbpubkey"
  [ -s "$n.pem" ] && [ -s "$n.avbpubkey" ] || { echo "failed to create $n"; exit 1; }
done
chmod 600 ./*.pk8
for n in $PAYLOAD; do chmod 600 "$n.pem"; done

{
  cat <<'MK'
# Verone Phone release keys (M3-05, M2-10), written by phone/make-release-keys.sh.
# Android's build finds platform, shared, media, ... and the modules' payload keys
# (NAME.pem, NAME.avbpubkey) next to the default certificate.
PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
PRODUCT_OTA_PUBLIC_KEYS := vendor/lineage-priv/keys/releasekey
# Bluetooth's SELinux policy takes bluetooth.x509.pem from this folder. Without this line
# it takes AOSP's sample certificate (build/make/core/config.mk), which does not sign
# Verone's Bluetooth app.
PRODUCT_MAINLINE_BLUETOOTH_SEPOLICY_DEV_CERTIFICATES := vendor/lineage-priv/keys/
# The system modules' containers and the apps inside them (LineageOS's list).
PRODUCT_CERTIFICATE_OVERRIDES := \
MK
  printf '    %s \\\n' $OVERRIDES | sed '$ s/ \\$//'
} > keys.mk
{
  echo "// Written by Verone's phone/make-release-keys.sh: the certificates named in keys.mk."
  for n in $CERTS; do
    printf '\nandroid_app_certificate {\n    name: "%s",\n    certificate: "%s",\n}\n' "$n" "$n"
  done
} > Android.bp

echo "keys: $(ls ./*.pk8 | wc -l) certificates, $(ls ./*.avbpubkey | wc -l) module payload keys"
echo "Lines for phone/release-certs.txt (public fingerprints only):"
for f in ./*.x509.pem; do
  echo "cert $(openssl x509 -in "$f" -outform DER | sha256sum | cut -c1-64) $(basename "$f" .x509.pem)"
done
for n in $PAYLOAD; do
  echo "avb $(sha256sum < "$n.avbpubkey" | cut -c1-64) $n"
done
