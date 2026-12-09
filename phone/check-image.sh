#!/usr/bin/env bash
# M2-10 step 2: the clean-image check. Run it on a Verone Phone image before it is published.
#
#   phone/check-image.sh IMAGE.tar|IMAGE.tar.lz4
#
# Each check prints PASS or FAIL, with what failed; the script exits with 1 if any fails.
#   1. Build: a user build with release-keys (system/build.prop).
#   2. Signatures: every app (.apk) and system module (.apex, .capex) carries a valid
#      signature by one of Verone's certificates (phone/release-certs.txt), and every
#      module's payload key is listed there too. The one exception, Android's CTS shim, is
#      accepted only for its own files and keys, as release-certs.txt explains. The
#      SELinux policy gives app roles only to those certificates (mac_permissions.xml),
#      plus the one LineageOS entry that release-certs.txt lists and explains.
#   3. No Google apps: no Google app folders or Google app files.
#   4. No ARM translator: no translator files. (The image names libndk_translation.so as
#      its native bridge, a setting; the files come only from the user's own download.)
#   5. No keys, no data: no adb_keys file (the root link /adb_keys must lead nowhere), no
#      private key files or PEM private keys, no files under /data.
#   6. Nothing from this computer: its adb key, the Git e-mail address and the home folder
#      (/home/LOGIN/) occur nowhere in the image, and the build settings (build.prop) do not
#      name the login or the host. (A login or host name can be an ordinary word that
#      Android itself contains, such as an example name in its SIP library, so only these
#      two forms are searched.) Values are never printed.
# Needs tar, python3 with `cryptography` (tests/m3/apk-certs.py), and lz4 for .lz4.
# Temporary files (the image's apps and modules, about 1 GB) go to ${TMPDIR:-/var/tmp}.
set -euo pipefail

IMG=${1:?usage: phone/check-image.sh IMAGE.tar|IMAGE.tar.lz4}
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
certs="$here/release-certs.txt"
W=$(mktemp -d "${TMPDIR:-/var/tmp}/verone-check.XXXXXX")
trap 'rm -rf -- "${W:?}"' EXIT
failed=0
result() {  # result STATUS NAME [DETAILS FILE]
  if [ "$1" = 0 ]; then echo "PASS  $2"; else echo "FAIL  $2"; failed=1; fi
  if [ -s "${3:-/dev/null}" ]; then sed 's/^/      /' "$3" | head -40; fi
}
img() { case "$IMG" in *.lz4) lz4 -dc -- "$IMG" ;; *) cat -- "$IMG" ;; esac; }
# Paths in Verone Phone's TAR start with "./" or not, depending on the layer.
strip() { sed -E 's#^\./##'; }

echo "Image: $IMG"
echo "       $(stat -c %s -- "$IMG") bytes, SHA-256 $(sha256sum -- "$IMG" | cut -c1-64)"
img | tar -tv > "$W/list-v"
img | tar -t | strip > "$W/list"
mkdir "$W/x"
img | tar -x -C "$W/x" --no-same-owner --no-same-permissions \
  --wildcards '*.apk' '*.apex' '*.capex' '*build.prop' '*mac_permissions.xml' 2> /dev/null || true

# 1. Build
prop() { sed -n "s/^$1=//p" "$W/x/system/build.prop" 2> /dev/null | head -1; }
echo "       $(prop ro.build.fingerprint)"
echo "       built by $(prop ro.build.user) on $(prop ro.build.host)"
s=1; [ "$(prop ro.build.type)" = user ] && [ "$(prop ro.build.tags)" = release-keys ] && s=0
result "$s" "1. a user build with release-keys (type $(prop ro.build.type), tags $(prop ro.build.tags))"

# 2. Signatures (cert lines of release-certs.txt: "cert SHA-256 name")
find "$W/x" -type f \( -name '*.apk' -o -name '*.apex' -o -name '*.capex' \) -print0 > "$W/files"
xargs -0 -r python3 -I "$repo/tests/m3/apk-certs.py" --tsv < "$W/files" > "$W/signers" || true
# The CTS shim's own files: its module and the apps inside it ([.] keeps awk's -v from
# reading backslashes).
shim='^system/apex(-unpacked)?/com[.]android[.]apex[.]cts[.]shim([.]apex$|/)'
: > "$W/shim-files"
awk -F'\t' -v x="$W/x/" -v shim="$shim" -v shims="$W/shim-files" '
  NR == FNR { split($0, a, " "); if (a[1] == "cert") ok[a[2]] = a[3]
              if (a[1] == "shim-cert") sc[a[2]] = 1; next }
  { p = $3; sub("^" x "(\\./)?", "", p)
    if ($1 !~ /^ok/) print p ": " $1
    else if (($2 in sc) && p ~ shim) print p > shims
    else if (!($2 in ok)) print p ": signed by " substr($4, 1, 60) " (" substr($2, 1, 16) "…)" }' \
  "$certs" "$W/signers" | sort > "$W/bad-signers"
n=$(tr -cd '\0' < "$W/files" | wc -c)
[ "$(wc -l < "$W/signers")" = "$n" ] ||
  echo "$((n - $(wc -l < "$W/signers"))) of $n files could not be read" >> "$W/bad-signers"
result "$([ -s "$W/bad-signers" ] && echo 1 || echo 0)" \
  "2a. $n apps and modules signed by Verone ($(wc -l < "$W/bad-signers") not; $(wc -l < "$W/shim-files") files of Android's CTS shim keep Android's test key)" \
  "$W/bad-signers"
# Payload keys (avb lines: "avb SHA-256 name"): the SHA-256 of each module's apex_pubkey.
find "$W/x" -type f \( -name '*.apex' -o -name '*.capex' \) -print0 |
  xargs -0 -r python3 -I -c 'import hashlib, sys, zipfile
for m in sys.argv[1:]:
    try:
        k = hashlib.sha256(zipfile.ZipFile(m).read("apex_pubkey")).hexdigest()
    except (KeyError, OSError, zipfile.BadZipFile):
        k = "-"
    print(k, m)' > "$W/avb"
awk -v x="$W/x/" -v shim='^system/apex/com[.]android[.]apex[.]cts[.]shim[.]apex$' '
  NR == FNR { if ($1 == "avb") ok[$2] = 1; if ($1 == "shim-avb") sa[$2] = 1; next }
  { p = $2; sub("^" x "(\\./)?", "", p)
    if (($1 in sa) && p ~ shim) next
    if (!($1 in ok)) print p }' "$certs" "$W/avb" | sort > "$W/bad-avb"
result "$([ -s "$W/bad-avb" ] && echo 1 || echo 0)" \
  "2b. module payload keys are Verone's ($(wc -l < "$W/bad-avb") not, apart from the CTS shim)" "$W/bad-avb"
# SELinux app roles: the certificates that mac_permissions.xml gives a role (seinfo) to.
find "$W/x" -type f -name '*mac_permissions.xml' -print0 |
  xargs -0 -r python3 -I -c 'import hashlib, re, sys
for f in sys.argv[1:]:
    for sig, body in re.findall(r"<signer signature=\"([0-9a-fA-F]+)\"\s*>(.*?)</signer>",
                                open(f).read(), re.S):
        for role in re.findall(r"seinfo value=\"([^\"]+)\"", body) or ["-"]:
            print(hashlib.sha256(bytes.fromhex(sig)).hexdigest(), role, f)' > "$W/mac"
awk -v x="$W/x/" 'NR == FNR { if ($1 == "cert") ok[$2] = 1; if ($1 == "policy-cert") pc[$2] = $3; next }
  { p = $3; sub("^" x "(\\./)?", "", p)
    if (!($1 in ok) && !(($1 in pc) && pc[$1] == $2))
      print p ": role " $2 " for certificate " substr($1, 1, 16) "…" }' "$certs" "$W/mac" |
  sort > "$W/bad-mac"
[ -s "$W/mac" ] || echo "no SELinux app roles found (mac_permissions.xml)" >> "$W/bad-mac"
result "$([ -s "$W/bad-mac" ] && echo 1 || echo 0)" \
  "2c. SELinux app roles go to Verone's certificates ($(wc -l < "$W/mac") roles, $(wc -l < "$W/bad-mac") not)" \
  "$W/bad-mac"

# 3. No Google apps. (AOSP's own com.google.android.mainline.patchlevel file is allowed.)
grep -iE '/(Prebuilt)?GmsCore|/Phonesky/|/GoogleServicesFramework/|/GoogleRestore/|/SetupWizard/|/Velvet/|/GoogleOneTimeInitializer/|/GooglePartnerSetup/|/GoogleCalendarSyncAdapter/|/GoogleContactsSyncAdapter/|com\.google\.android\.(gms|gsf|vending|setupwizard|apps\.restore)|/etc/(permissions|default-permissions|sysconfig)/[^/]*google|verone-google-setup' "$W/list" |
  grep -v 'com\.google\.android\.mainline\.patchlevel' > "$W/google" || true
result "$([ -s "$W/google" ] && echo 1 || echo 0)" "3. no Google apps" "$W/google"

# 4. No ARM translator
grep -iE 'ndk_translation|houdini|/(lib|lib64|bin)/arm(64)?/|binfmt' "$W/list" > "$W/arm" || true
result "$([ -s "$W/arm" ] && echo 1 || echo 0)" "4. no ARM translator" "$W/arm"

# 5. No keys, no data
{
  grep -E '^-' "$W/list-v" | grep -E '(^|/| )adb_keys$' | sed 's/^/adb_keys file: /' || true
  grep -E '(^|/)product/etc/security/adb_keys$' "$W/list" | sed 's/^/adb_keys file: /' || true
  grep -iE '\.(pk8|p12|pfx|jks|bks|keystore)$|/id_(rsa|ecdsa|ed25519)$' "$W/list" |
    sed 's/^/key file: /' || true
  grep -E '^-' "$W/list-v" | grep -E ' (\./)?data/' | sed 's/^/file under \/data: /' || true
} > "$W/keys"
pem=$(img | grep -a -A1 -E -- '-----BEGIN ([A-Z0-9]+ )*PRIVATE KEY-----' |
  grep -a -cE '^[A-Za-z0-9+/=]{40,}' || true)
[ "$pem" = 0 ] || echo "PEM private keys: $pem" >> "$W/keys"
result "$([ -s "$W/keys" ] && echo 1 || echo 0)" "5. no keys and no data" "$W/keys"

# 6. Nothing from this computer (labels only; the values stay in the temporary folder)
login=$(id -un)
host=$(cat /etc/hostname 2> /dev/null || hostname)
: > "$W/labels"; : > "$W/values"
add() { [ -n "$2" ] && { printf '%s\n' "$1" >> "$W/labels"; printf '%s\n' "$2" >> "$W/values"; }; }
add "this computer's adb key" "$(awk 'NR == 1 { print $1 }' "$HOME/.android/adbkey.pub" 2> /dev/null)"
add "the Git e-mail address" "$(git config --global user.email 2> /dev/null || true)"
add "this computer's home folder" "/home/$login/"
img | grep -a -o -F -f "$W/values" | sort | uniq -c > "$W/hits" || true
: > "$W/mine"
paste -d '\t' "$W/labels" "$W/values" | while IFS=$'\t' read -r label value; do
  c=$(awk -v v="$value" '$2 == v { print $1 }' "$W/hits")
  [ -z "$c" ] || echo "$label: found $c times" >> "$W/mine"
done
find "$W/x" -name '*build.prop' -exec awk -F= -v a="$login" -v b="$host" \
  '$2 == a || $2 == b { print FILENAME; nextfile }' {} + |
  sed "s#^$W/x/##" | strip | sed 's/^/the login or host name in /' >> "$W/mine"
result "$([ -s "$W/mine" ] && echo 1 || echo 0)" \
  "6. nothing from this computer ($(paste -sd, "$W/labels" | sed 's/,/, /g'), the login and host names)" "$W/mine"

exit "$failed"
