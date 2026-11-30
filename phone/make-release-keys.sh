#!/usr/bin/env bash
# Creates Verone Phone's private release keys on the build machine (M3-05) and the
# keys.mk that LineageOS includes from vendor/lineage-priv/keys (vendor/lineage/config/
# common.mk: "-include vendor/lineage-priv/keys/keys.mk"), so builds are signed inline.
#
# The keys are Verone's master keys: whoever has them can ship updates that Verone Phone
# accepts, and if they are lost, updates can no longer install over existing phones.
# They never go into Git. The owner keeps a backup (see docs/phases/m3.md, M3-05).
#
#   ~/verone-phone/make-release-keys.sh        (on the build machine, once)
set -euo pipefail
TREE="$HOME/lineage"
KEYS="$TREE/vendor/lineage-priv/keys"
SUBJECT='/C=IN/O=Verone/OU=Verone Phone/CN=Verone release'
# Android 16's certificate names (build/make/target/product/security), with
# "releasekey" in place of "testkey"; cts_uicc_2021 is for CTS only.
NAMES="releasekey platform shared media networkstack sdk_sandbox bluetooth nfc"

[ -e "$KEYS/releasekey.pk8" ] && { echo "keys already exist in $KEYS; not overwriting"; exit 1; }
mkdir -p "$KEYS" && chmod 700 "$TREE/vendor/lineage-priv" "$KEYS"
cd "$KEYS"
for n in $NAMES; do
  # make_key asks for a password once; an empty one keeps builds unattended.
  echo "" | "$TREE/development/tools/make_key" "$n" "$SUBJECT" >/dev/null 2>&1 || true
  [ -s "$n.pk8" ] && [ -s "$n.x509.pem" ] || { echo "failed to create $n"; exit 1; }
done
chmod 600 ./*.pk8
cat > keys.mk <<'MK'
# Verone Phone release keys (M3-05). Android's build finds platform, shared, media, ...
# next to the default certificate.
PRODUCT_DEFAULT_DEV_CERTIFICATE := vendor/lineage-priv/keys/releasekey
PRODUCT_OTA_PUBLIC_KEYS := vendor/lineage-priv/keys/releasekey
MK
echo "created: $(ls "$KEYS" | tr '\n' ' ')"
for n in $NAMES; do
  printf '%-14s %s\n' "$n" "$(openssl x509 -in "$n.x509.pem" -noout -fingerprint -sha256 | cut -d= -f2)"
done
