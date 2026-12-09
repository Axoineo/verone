#!/usr/bin/env bash
# M3-04 on the owner's laptop: M4's "Set up Google" and "Add ARM apps" steps
# (docs/phone-first-plan.md) by hand, on a fresh Verone Phone without host rights
# (rootless Podman, M2-09). Nothing here leaves the laptop (D-008); nothing uses sudo.
#
#   tests/m3/first-run.sh build TAR GAPPS_ZIP SDK_ZIP
#       The local layers. Imports TAR (the image, .tar or .tar.lz4); adds MindTheGapps 16 (checked by gapps-layer.sh)
#       with GSF 14 from MindTheGapps 14 in place of GSF 16 (A-30), then Google's
#       translator (arm-layer.sh; files only, since the image names it as the native
#       bridge).
#   tests/m3/first-run.sh start
#       Fresh data, the laptop's GPU, adb on 127.0.0.1:PORT only; registers this
#       computer's adb key (release builds accept only known keys); prints the phone's
#       Google ID once Google Play services has one. The owner registers it at
#       https://www.google.com/android/uncertified/ (Verone never fills in that form).
#   tests/m3/first-run.sh restart
#       Restarts the phone after the registration and keeps hard links to what the Play
#       Store downloads. The owner signs in, then waits until the Play Store has
#       downloaded Google Play services (its install fails beside GSF 14, A-28).
#   tests/m3/first-run.sh finish
#       Checks the captured Google Play services (Google's rotated key, every file),
#       builds the same image with GSF 16 dated now, restarts the same data on it,
#       installs them, restarts and reports.
#   tests/m3/first-run.sh update TAR GAPPS_ZIP SDK_ZIP
#       A new Verone Phone image under the same data, after finish (M4's image updates):
#       stops the phone, rebuilds the local layers on TAR with GSF 16 dated now, and
#       starts the phone's data on it.
set -euo pipefail
NAME="${NAME:-m304}"; PORT="${PORT:-15555}"
M3="${M3_DIR:-$HOME/verone-m3}"; W="$M3/first-run"; WORK="${WORK:-$HOME/verone-m209/$NAME}"
ZIP14="${ZIP14:-$HOME/.local/share/verone-phase0/gapps/dl/mindthegapps.zip}"
MD5_14="a827a84ccb0cf5914756e8561257ed13"   # MindTheGapps-14.0.0-x86_64-20240226 (A-04)
GSF=system/system_ext/priv-app/GoogleServicesFramework
here="$(cd "$(dirname "$0")" && pwd)"
A=(adb -s "127.0.0.1:$PORT")
mkdir -p "$W"

# gsf_layer FROM NAME APK: FROM with APK as Google Services Framework, given a new
# modification time (Android's package cache keys on path and time, and both packages'
# GSF files carry the zip date 2009-01-01, A-28). --no-cache: Podman would otherwise
# reuse an earlier layer with the same content, and with it the earlier time.
gsf_layer() {
  local d="$W/$2"; rm -rf "$d"; mkdir -p "$d/$GSF"
  cp "$3" "$d/$GSF/GoogleServicesFramework.apk"; touch "$d/$GSF/GoogleServicesFramework.apk"
  printf 'FROM %s\nCOPY system /system\n' "$1" > "$d/Dockerfile"
  podman build -q --no-cache -t "verone-phone:$2" "$d" >/dev/null
}

boot() {   # boot IMAGE KEEP_DATA
  KEEP_DATA="$2" MODE=minimal SECCOMP=default IMG="$1" ADB="127.0.0.1:$PORT" WORK="$WORK" \
    bash "$here/../m2/rootless-boot.sh" none "$NAME" host
}

wait_boot() {
  SECONDS=0
  until [ "$(podman exec "$NAME" getprop sys.boot_completed 2>/dev/null)" = 1 ]; do
    [ $SECONDS -lt 240 ] || { echo "not booted after 240 s"; return 1; }; sleep 2
  done
  echo "booted in ${SECONDS}s"
}

connect() {
  adb disconnect "127.0.0.1:$PORT" >/dev/null 2>&1 || true
  for _ in $(seq 1 20); do
    adb connect "127.0.0.1:$PORT" >/dev/null 2>&1 || true
    [ "$("${A[@]}" get-state 2>/dev/null)" = device ] && { echo "adb: 127.0.0.1:$PORT"; return 0; }
    sleep 2
  done
  echo "adb did not connect"; return 1
}

# The phone's Google ID (A-05): Google Play services' own gservices database, or the
# Services Framework's while the 2022 Google Play services runs.
google_id() {
  local t db id=""; t=$(mktemp -d "$W/gid.XXXXXX")
  for db in /data/data/com.google.android.gms/databases/gservices.db \
            /data/data/com.google.android.gsf/databases/gservices.db; do
    podman exec "$NAME" cat "$db" > "$t/g.db" 2>/dev/null || continue
    podman exec "$NAME" cat "$db-wal" > "$t/g.db-wal" 2>/dev/null || rm -f "$t/g.db-wal"
    id=$(sqlite3 "$t/g.db" "select value from main where name='android_id'" 2>/dev/null || true)
    [ -n "$id" ] && break
  done
  rm -rf "$t"; [ -n "$id" ] && echo "$id"
}

# Hard links to every APK of every install session (/data/app/vmdl*.tmp): a failed install
# deletes its session folder, the links keep the files. Stopped by its pid file.
capture_start() {
  podman exec -d "$NAME" sh -c 'c=/data/local/tmp/verone-capture; mkdir -p $c; echo $$ > $c.pid
    while :; do
      for f in /data/app/vmdl*.tmp/*.apk; do
        [ -f "$f" ] || continue
        s=${f%/*}; s=${s##*/}; mkdir -p "$c/$s"
        [ -e "$c/$s/${f##*/}" ] || ln "$f" "$c/$s/" 2>/dev/null
      done
      sleep 0.2
    done'
  echo "keeping what the Play Store downloads"
}

report() {
  podman exec "$NAME" sh -c '
    echo "build: $(getprop ro.build.type) $(getprop ro.build.tags); native bridge $(getprop ro.dalvik.vm.native.bridge); ABIs $(getprop ro.product.cpu.abilist)"
    # awk reads to the end: dumpsys complains of a broken pipe when its reader stops early.
    v() { dumpsys package "$1" | awk "/versionName/ && !n++" | tr -d " "; }
    echo "Google Play services: $(v com.google.android.gms)"
    echo "Services Framework: $(v com.google.android.gsf)"
    echo "Play Store: $(v com.android.vending)"
    # Accounts only (the authenticator line also names com.google); no names printed.
    echo "Google accounts on the phone: $(dumpsys account | grep -c "Account {name=.*type=com.google}")"'
  echo "SERVICE_INVALID in the log: $(podman exec "$NAME" logcat -d -b all 2>/dev/null | grep -c SERVICE_INVALID || true)"
  # A socket from the phone's shell needs the same per-UID network rule as an app's (A-26):
  # without it the answer is "Network is unreachable" instead of "204 No Content".
  echo "Web from the phone: $("${A[@]}" shell 'printf "GET /generate_204 HTTP/1.0\r\nHost: connectivitycheck.gstatic.com\r\n\r\n" |
    toybox nc -w 5 connectivitycheck.gstatic.com 80 2>&1 | head -1' | tr -d '\r')"
}

case "${1:-}" in
build)
  TAR="${2:?TAR}"; ZIP="${3:?GAPPS_ZIP}"; SDK="${4:?SDK_ZIP}"
  [ "$(md5sum "$ZIP14" | cut -d' ' -f1)" = "$MD5_14" ] || { echo "checksum mismatch: $ZIP14"; exit 1; }
  for t in fr-final fr-setup fr-gapps14 fr-gapps fr; do podman rmi -f "verone-phone:$t" >/dev/null 2>&1 || true; done
  case "$TAR" in *.lz4) lz4 -dc "$TAR" ;; *) cat "$TAR" ;; esac |
    podman import -q -c 'ENTRYPOINT ["/init", "androidboot.hardware=redroid"]' - verone-phone:fr >/dev/null
  echo "imported verone-phone:fr"
  # Set up Google, steps 2-3.
  ENGINE=podman TAG=verone-phone:fr-gapps "$here/gapps-layer.sh" "$ZIP" verone-phone:fr
  rm -rf "$W/gsf14-src"; mkdir -p "$W/gsf14-src"
  bsdtar -xf "$ZIP14" -C "$W/gsf14-src" "$GSF/GoogleServicesFramework.apk"
  python3 -I "$here/apk-certs.py" "$W/gsf14-src/$GSF/GoogleServicesFramework.apk" | grep -q '^ok (v3) *7ce83c1b' ||
    { echo "GSF 14: not Google's rotated key"; exit 1; }
  gsf_layer verone-phone:fr-gapps fr-gapps14 "$W/gsf14-src/$GSF/GoogleServicesFramework.apk"
  echo "built verone-phone:fr-gapps14 (GSF 14)"
  # Add ARM apps, steps 2-4.
  ENGINE=podman TAG=verone-phone:fr-setup "$here/arm-layer.sh" "$SDK" verone-phone:fr-gapps14
  podman images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep 'verone-phone:fr' ;;
start)
  podman image exists verone-phone:fr-setup || { echo "run build first"; exit 1; }
  boot verone-phone:fr-setup 0
  podman exec -i "$NAME" sh -c 'cat >> /data/misc/adb/adb_keys; chmod 640 /data/misc/adb/adb_keys
    chown system:shell /data/misc/adb/adb_keys' < "$HOME/.android/adbkey.pub"
  podman exec "$NAME" setprop persist.sys.timezone "$(timedatectl show -p Timezone --value 2>/dev/null || echo UTC)"
  connect
  echo "waiting for the phone's Google ID (Google Play services checks in over the network) ..."
  id=""; for _ in $(seq 1 60); do id=$(google_id) && break; sleep 5; done
  [ -n "$id" ] || { echo "no Google ID yet"; exit 1; }
  echo "Google ID: $id  ->  register it at https://www.google.com/android/uncertified/" ;;
restart)
  podman restart -t 10 "$NAME" >/dev/null; wait_boot; connect; capture_start ;;
finish)
  podman exec "$NAME" sh -c 'kill "$(cat /data/local/tmp/verone-capture.pid)"' 2>/dev/null || true
  rm -rf "$W/capture"; mkdir -p "$W/capture"
  podman cp "$NAME:/data/local/tmp/verone-capture/." "$W/capture/"
  # Google Play services' session: base.apk with its *Dynamite* splits; the fullest one.
  best=$(for s in "$W"/capture/vmdl*.tmp; do
           [ -f "$s/base.apk" ] && compgen -G "$s/*Dynamite*.apk" >/dev/null || continue
           echo "$(find "$s" -name '*.apk' | wc -l) $(du -sb "$s" | cut -f1) $s"
         done | sort -n -k1,1 -k2,2 | tail -1 | cut -d' ' -f3-)
  [ -n "$best" ] || { echo "no download of Google Play services was kept"; exit 1; }
  # Signer 5f239127... with the rotation chain from Google's f0fd6c5b... (A-28); a valid
  # v2/v3 signature also proves each file is complete.
  bad=$(python3 -I "$here/apk-certs.py" "$best"/*.apk | grep -v '^ok (v3) *5f2391277b1dbd48' || true)
  [ -z "$bad" ] || { echo "unexpected signature:"; echo "$bad"; exit 1; }
  echo "Google Play services: $(find "$best" -name '*.apk' | wc -l) files, all signed with Google's key"
  # GSF 16 again, from the package gapps-layer.sh checked, built now: its file must be newer
  # than the package cache the phone wrote when it first parsed GSF 14, or Android keeps
  # using that cache (a file dated before the first boot is ignored).
  gsf_layer verone-phone:fr-setup fr-final "$M3/layer-gapps/files/$GSF/GoogleServicesFramework.apk"
  boot verone-phone:fr-final 1
  connect
  (cd "$best" && "${A[@]}" install-multiple -r base.apk $(ls -- *.apk | grep -vx base.apk))
  podman restart -t 10 "$NAME" >/dev/null; wait_boot; connect
  report ;;
update)
  # Stopped first, so its data is written out before build removes the old images (and
  # with them the stopped container; the data volume stays).
  podman stop -t 10 "$NAME" >/dev/null 2>&1 || true
  "$0" build "${2:?TAR}" "${3:?GAPPS_ZIP}" "${4:?SDK_ZIP}"
  gsf_layer verone-phone:fr-setup fr-final "$M3/layer-gapps/files/$GSF/GoogleServicesFramework.apk"
  boot verone-phone:fr-final 1; wait_boot; connect
  report ;;
report) report ;;
*) sed -n '2,27p' "$0"; exit 1 ;;
esac
