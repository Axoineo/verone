#!/usr/bin/env bash
# Throwaway test phones for milestone M1 (docs/phases/m1.md).
#
#   tests/m1/phone.sh start NAME IMAGE WIDTHxHEIGHT DPI [EXTRA_BOOT_PARAMETER...]
#   tests/m1/phone.sh inspect NAME      # what the phone declares (M1-02)
#   tests/m1/phone.sh window NAME       # show it with scrcpy
#   tests/m1/phone.sh shot NAME FILE    # save a screenshot
#   tests/m1/phone.sh remove NAME       # remove the phone and its data
#
# Phones run like Verone runs them: privileged, data in a folder of their own, GPU
# drawing on the Intel chip. Their data lives under $M1_DIR/phones/NAME, never in the
# owner's Verone data home.
set -euo pipefail

M1_DIR="${M1_DIR:-$HOME/.local/share/verone-m1}"
HELPER="alpine@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf"
GPU_NODE="${GPU_NODE:-/dev/dri/renderD128}"

die() { printf 'phone.sh: %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 2; }
container() { echo "m1-$1"; }
address() { docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' "$(container "$1")"; }
serial() { echo "$(address "$1"):5555"; }
on_phone() { docker exec "$(container "$1")" sh -c "$2"; }

start() {
  local name="$1" image="$2" size="$3" dpi="$4"; shift 4
  local data="$M1_DIR/phones/$name"
  docker inspect "$(container "$name")" >/dev/null 2>&1 && die "phone $name exists; remove it first"
  [ -e "$data" ] && die "$data exists; remove the phone first so it starts with fresh data"
  mkdir -p "$data"
  docker run -d --privileged --name "$(container "$name")" -v "$data:/data" "$image" \
    "androidboot.redroid_width=${size%x*}" "androidboot.redroid_height=${size#*x}" \
    "androidboot.redroid_dpi=$dpi" androidboot.redroid_gpu_mode=host \
    "androidboot.redroid_gpu_node=$GPU_NODE" "$@" >/dev/null
  SECONDS=0
  until [ "$(on_phone "$name" 'getprop sys.boot_completed' 2>/dev/null)" = 1 ]; do
    [ "$SECONDS" -lt 180 ] || die "no finished boot after 180 s; see: docker logs $(container "$name")"
    sleep 1
  done
  adb connect "$(serial "$name")" >/dev/null
  echo "phone $name booted in ${SECONDS}s at $(serial "$name")"
}

inspect() {
  local name="$1"
  on_phone "$name" '
    echo "android: $(getprop ro.build.version.release) (API $(getprop ro.build.version.sdk)), build $(getprop ro.build.type)"
    echo "model: $(getprop ro.product.manufacturer) $(getprop ro.product.model)"
    echo "device type (ro.build.characteristics): $(getprop ro.build.characteristics)"
    echo "phone and type features:"; pm list features | sed "s/^feature://" | grep -E "telephony|hardware\.type\.|sensor|camera$" | sort | sed "s/^/  /"
    echo "modem service:"; getprop | grep -iE "ril|radio" | grep -iE "svc|daemon|libril|ril.impl|radio.noril" | sed "s/^/  /"
    echo "screen: $(wm size | tr "\n" " ") $(wm density | tr "\n" " ")"
  '
  local size density w h
  size=$(on_phone "$name" 'wm size' | grep -oE '[0-9]+x[0-9]+' | tail -1)
  density=$(on_phone "$name" 'wm density' | grep -oE '[0-9]+' | tail -1)
  w=${size%x*}; h=${size#*x}
  echo "smallest width: $(( (w < h ? w : h) * 160 / density )) dp (under 600 dp is phone-sized)"
}

window() { exec scrcpy -s "$(serial "$1")" --audio-codec=raw --window-title="M1 test phone $1"; }

shot() { adb -s "$(serial "$1")" exec-out screencap -p > "$2"; echo "saved $2"; }

remove() {
  local name="$1"
  adb disconnect "$(serial "$name" 2>/dev/null)" >/dev/null 2>&1 || true
  docker rm -f "$(container "$name")" >/dev/null 2>&1 || true
  if [ -e "$M1_DIR/phones/$name" ]; then
    # The phone's files belong to root inside Android; a helper container removes them.
    docker run --rm -v "$M1_DIR/phones:/phones" "$HELPER" rm -rf "/phones/$name"
  fi
  echo "phone $name removed"
}

[ $# -ge 2 ] || usage
command="$1"; shift
case "$command" in
  start) [ $# -ge 4 ] || usage; start "$@" ;;
  inspect|window|remove) inspect_name="$1"; "$command" "$inspect_name" ;;
  shot) [ $# -eq 2 ] || usage; shot "$1" "$2" ;;
  *) usage ;;
esac
