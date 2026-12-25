#!/bin/sh
# PHASE 4 REPAIR – runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# Mode: Wireless client (5 GHz -> <UPLINK_SSID>_5G) + routed NAT. LAN stays 192.168.2.1 with DHCP on.
# Safety: full backup first + automatic rollback after 5 min unless /tmp/keep_config exists.
set -e
TS=$(date +%Y%m%d_%H%M%S)
BK=/etc/config/backup_pre_airtel
mkdir -p $BK
for f in network wireless dhcp firewall; do cp /etc/config/$f $BK/$f; done
sysupgrade -b /tmp/backup_pre_airtel.tar.gz
echo "BACKUP_DONE $BK + /tmp/backup_pre_airtel.tar.gz"

# --- Auto-rollback watchdog (5 min) ---
cat > /tmp/rollback.sh <<'RB'
#!/bin/sh
BK=/etc/config/backup_pre_airtel
for f in network wireless dhcp firewall; do cp $BK/$f /etc/config/$f; done
/etc/init.d/network restart; /etc/init.d/firewall restart; /etc/init.d/dnsmasq restart; wifi reload
logger -t airtel-fix "ROLLBACK APPLIED"
RB
chmod +x /tmp/rollback.sh
rm -f /tmp/keep_config
nohup sh -c 'sleep 300; [ -f /tmp/keep_config ] || /tmp/rollback.sh' </dev/null >/dev/null 2>&1 &
echo "WATCHDOG_ARMED (touch /tmp/keep_config within 5 min to keep changes)"

# 1) Upstream Wi-Fi client: correct SSID for the 5 GHz radio
uci set wireless.wifinet3.ssid='<UPLINK_SSID>_5G'

# 2) Upstream interface: DHCP from Airtel instead of conflicting static 192.168.1.8
uci delete network.wwan_etnder.ipaddr
uci delete network.wwan_etnder.netmask
uci delete network.wwan_etnder.gateway
uci delete network.wwan_etnder.dns
uci set network.wwan_etnder.proto='dhcp'

# 3) Remove relayd pseudo-bridge (relayd package stays installed, just unused)
uci delete network.bridge_wifi_lan

# 4) LAN DHCP server back on (192.168.2.100-249) - management IP 192.168.2.1 unchanged
uci -q delete dhcp.lan.ignore || true
uci set dhcp.lan.dhcpv4='server'

# 5) Firewall: separate wan zone with NAT for the upstream
uci set firewall.@zone[0].network='lan'
uci add firewall zone >/dev/null
uci set firewall.@zone[-1].name='wan'
uci set firewall.@zone[-1].network='wwan_etnder'
uci set firewall.@zone[-1].input='REJECT'
uci set firewall.@zone[-1].output='ACCEPT'
uci set firewall.@zone[-1].forward='REJECT'
uci set firewall.@zone[-1].masq='1'
uci set firewall.@zone[-1].mtu_fix='1'
uci add firewall forwarding >/dev/null
uci set firewall.@forwarding[-1].src='lan'
uci set firewall.@forwarding[-1].dest='wan'
uci add firewall rule >/dev/null
uci set firewall.@rule[-1].name='Allow-DHCP-Renew'
uci set firewall.@rule[-1].src='wan'
uci set firewall.@rule[-1].proto='udp'
uci set firewall.@rule[-1].dest_port='68'
uci set firewall.@rule[-1].family='ipv4'
uci set firewall.@rule[-1].target='ACCEPT'
uci add firewall rule >/dev/null
uci set firewall.@rule[-1].name='Allow-Ping'
uci set firewall.@rule[-1].src='wan'
uci set firewall.@rule[-1].proto='icmp'
uci set firewall.@rule[-1].icmp_type='echo-request'
uci set firewall.@rule[-1].family='ipv4'
uci set firewall.@rule[-1].target='ACCEPT'

uci changes
uci commit
/etc/init.d/relayd stop 2>/dev/null || true
/etc/init.d/network restart
/etc/init.d/firewall restart
/etc/init.d/dnsmasq restart
echo "APPLIED_$TS"
