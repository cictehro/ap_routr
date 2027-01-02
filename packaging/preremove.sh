#!/bin/bash
case "$1" in 1|upgrade) exit 0 ;; esac
[ -d /run/systemd/system ] || exit 0
/usr/lib/ap-routr/helper stop >/dev/null 2>&1
systemctl disable --now hotspot-keeper hotspot-portal ap-routr-update.timer >/dev/null 2>&1
command -v firewall-cmd >/dev/null && firewall-cmd --permanent --delete-policy=hotspot-out >/dev/null 2>&1 && firewall-cmd --reload >/dev/null 2>&1
command -v semodule >/dev/null && semodule -r ap-routr >/dev/null 2>&1
exit 0
