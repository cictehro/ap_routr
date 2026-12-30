#!/bin/bash
set -e
OUT=$(realpath "$1")
BD=$(mktemp -d)
trap 'rm -rf "$BD"' EXIT
if [ -n "$HOSTAPD_SRC" ]; then
  cp -a "$HOSTAPD_SRC/." "$BD/"
else
  curl -fsSL https://w1.fi/releases/hostapd-2.11.tar.gz | tar -xz --strip-components=1 -C "$BD"
fi

python3 - "$BD" <<'PY'
import sys

def patch(path, old, new):
    text = open(path).read()
    if text.count(old) != 1:
        sys.exit(f"patch does not fit {path}")
    open(path, "w").write(text.replace(old, new))

root = sys.argv[1]
patch(f"{root}/src/ap/hw_features.c",
      "if (!iface->conf->secondary_channel || iface->conf->no_pri_sec_switch)",
      'if (getenv("AP_ROUTR_WIDE") || !iface->conf->secondary_channel || iface->conf->no_pri_sec_switch)')
patch(f"{root}/src/drivers/driver_nl80211.c",
      "\tif (drv->hostapd || bss->static_ap)\n\t\tnlmode = NL80211_IFTYPE_AP;\n",
      "\tif (drv->hostapd || bss->static_ap)\n\t\tnlmode = nl80211_get_ifmode(bss) == NL80211_IFTYPE_P2P_GO ?\n\t\t\tNL80211_IFTYPE_P2P_GO : NL80211_IFTYPE_AP;\n")
PY

printf '%s\n' CONFIG_DRIVER_NL80211=y CONFIG_LIBNL32=y CONFIG_IEEE80211N=y CONFIG_IEEE80211AC=y CONFIG_IEEE80211AX=y \
  CONFIG_NO_ACCOUNTING=y CONFIG_NO_RADIUS=y CONFIG_NO_VLAN=y CONFIG_CTRL_IFACE=y CONFIG_TLS=internal \
  CONFIG_INTERNAL_LIBTOMMATH=y CONFIG_INTERNAL_LIBTOMMATH_FAST=y > "$BD/hostapd/.config"
make -C "$BD/hostapd" -j"$(nproc)" hostapd
install -m 755 "$BD/hostapd/hostapd" "$OUT"
