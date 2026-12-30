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
systemctl start ap-routr-update.timer
echo "Top-bar menu on GNOME: log out and in, then run: gnome-extensions enable hotspot@local"
exit 0
