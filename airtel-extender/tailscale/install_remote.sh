#!/bin/sh
# Runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# Installs Tailscale for remote management (no public port opened; works behind Airtel CGNAT).
set -e
BK=/etc/config/backup_pre_tailscale
mkdir -p $BK; cp /etc/config/network /etc/config/firewall $BK/

# 1) Packages (kmod-tun comes as a dependency) + LuCI page
apk update >/dev/null
apk add tailscale luci-app-tailscale-community
/etc/init.d/tailscale enable
/etc/init.d/tailscale restart
sleep 5

# 2) Network interface + firewall zone for tailscale0
#    input ACCEPT  -> LuCI/SSH reachable only from YOUR tailnet devices
#    forward -> lan -> lets the phone reach 192.168.2.x via subnet route
uci set network.tailscale=interface
uci set network.tailscale.proto='none'
uci set network.tailscale.device='tailscale0'
uci add firewall zone >/dev/null
uci set firewall.@zone[-1].name='tailscale'
uci set firewall.@zone[-1].network='tailscale'
uci set firewall.@zone[-1].input='ACCEPT'
uci set firewall.@zone[-1].output='ACCEPT'
uci set firewall.@zone[-1].forward='ACCEPT'
uci add firewall forwarding >/dev/null
uci set firewall.@forwarding[-1].src='tailscale'
uci set firewall.@forwarding[-1].dest='lan'
uci commit network; uci commit firewall
/etc/init.d/network reload
/etc/init.d/firewall restart

# 3) Bring Tailscale up (prints a login URL for the user; runs detached)
rm -f /tmp/ts_up.log
start-stop-daemon -S -b -x /bin/sh -- -c 'tailscale up --hostname=jio-extender --advertise-routes=192.168.2.0/24 --accept-dns=false > /tmp/ts_up.log 2>&1'
sleep 8
echo "--- login link"; grep -Eo 'https://login.tailscale.com/[^ ]+' /tmp/ts_up.log || cat /tmp/ts_up.log
echo TAILSCALE_INSTALLED
