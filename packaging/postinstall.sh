#!/bin/bash
getent group hsportal >/dev/null || groupadd -r hsportal

if command -v semodule >/dev/null && selinuxenabled 2>/dev/null; then
  semodule -i /usr/lib/ap-routr/ap-routr.cil || echo "Could not load the SELinux rule"
  restorecon -RF /usr/lib/ap-routr
fi

if command -v firewall-cmd >/dev/null && firewall-cmd --state >/dev/null 2>&1; then
  if ! firewall-cmd --permanent --get-policies | tr ' ' '\n' | grep -qx hotspot-out; then
    firewall-cmd --permanent --new-policy=hotspot-out >/dev/null
    firewall-cmd --permanent --policy=hotspot-out --add-ingress-zone=trusted >/dev/null
    firewall-cmd --permanent --policy=hotspot-out --add-egress-zone=ANY >/dev/null
    firewall-cmd --permanent --policy=hotspot-out --set-target=ACCEPT >/dev/null
    firewall-cmd --reload >/dev/null
  fi
fi

[ -d /run/systemd/system ] || exit 0
systemctl daemon-reload
if [ -e /usr/local/bin/hotspot-helper ]; then
  echo "An older manual install is still active. Run: sudo /usr/lib/ap-routr/migrate"
  exit 0
fi
/usr/lib/ap-routr/helper init
systemctl reload NetworkManager
systemctl enable hotspot-keeper hotspot-portal ap-routr-update.timer
systemctl restart hotspot-keeper hotspot-portal
pkill -P 1 -f '^iw event$'
systemctl start ap-routr-update.timer
for pid in $(pgrep -f '^(/usr/bin/)?python3 /usr/bin/ap-routr$'); do
  uid=$(stat -c %u "/proc/$pid")
  args=()
  while IFS= read -r -d '' v; do
    case $v in WAYLAND_DISPLAY=*|DISPLAY=*|XAUTHORITY=*) args+=("--setenv=$v") ;; esac
  done < "/proc/$pid/environ"
  kill "$pid"
  for i in $(seq 1 50); do kill -0 "$pid" 2>/dev/null || break; sleep 0.1; done
  systemd-run --quiet --user --machine="$uid@.host" --collect "${args[@]}" /usr/bin/ap-routr || echo "Open Hotspot again to see the new version"
done
echo "Top-bar menu on GNOME: log out and in, then run: gnome-extensions enable hotspot@local"
exit 0
