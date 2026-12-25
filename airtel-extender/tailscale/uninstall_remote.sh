#!/bin/sh
# Runs ON the router: removes Tailscale completely and restores network/firewall configs.
tailscale logout 2>/dev/null
/etc/init.d/tailscale stop 2>/dev/null; /etc/init.d/tailscale disable 2>/dev/null
apk del luci-app-tailscale-community tailscale
BK=/etc/config/backup_pre_tailscale
cp $BK/network $BK/firewall /etc/config/
/etc/init.d/network reload; /etc/init.d/firewall restart
echo TAILSCALE_REMOVED
