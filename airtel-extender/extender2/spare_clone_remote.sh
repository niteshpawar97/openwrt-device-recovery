#!/bin/sh
# Runs ON extender 2 (JIDU6J11). DO NOT RUN WITHOUT USER APPROVAL.
# Turns it into a ready-to-swap SPARE of extender 1 (JIDU6J01). SSIDs <LOCAL_SSID>_2G/<LOCAL_SSID>_5G (user choice), LAN 192.168.3.1.
# stdin line 1 = <UPLINK_SSID> key, line 2 = <LOCAL_SSID> key (both from extender 1's backup; never printed).
set -e
IFS= read -r AIRTEL; IFS= read -r MYHOME
[ ${#AIRTEL} -ge 8 ] && [ ${#MYHOME} -ge 8 ] || { echo "KEYS MISSING - abort"; exit 1; }
BK=/etc/config/backup_pre_spare
mkdir -p $BK; cp /etc/config/network /etc/config/wireless /etc/config/dhcp /etc/config/firewall /etc/config/system $BK/

# --- system
uci set system.@system[0].hostname='OpenWrt-spare'

# --- network: LAN stays 192.168.3.1 (no clash with extender 1), uplink interface wwan_etnder (DHCP)
uci set network.wwan_etnder=interface
uci set network.wwan_etnder.proto='dhcp'
# (wired WAN port 'wan' kept as is: the spare can also take an Ethernet uplink)

# --- wireless: same settings as extender 1, names with 2
uci set wireless.radio0.channel='8'
uci set wireless.radio0.htmode='HE40'
uci set wireless.radio1.channel='36'
uci set wireless.radio1.htmode='HE80'
uci set wireless.default_radio0.ssid='<LOCAL_SSID>_2G'
uci set wireless.default_radio0.encryption='psk2+ccmp'
uci set wireless.default_radio0.key="$MYHOME"
uci set wireless.default_radio1.ssid='<LOCAL_SSID>_5G'
uci set wireless.default_radio1.encryption='psk2+ccmp'
uci set wireless.default_radio1.key="$MYHOME"
uci set wireless.wifinet3=wifi-iface
uci set wireless.wifinet3.device='radio0'
uci set wireless.wifinet3.mode='sta'
uci set wireless.wifinet3.network='wwan_etnder'
uci set wireless.wifinet3.ssid='<UPLINK_SSID>'
uci set wireless.wifinet3.encryption='psk2'
uci set wireless.wifinet3.key="$AIRTEL"
AIRTEL=""; MYHOME=""

# --- dhcp: LAN server (already default), same range as extender 1
uci set dhcp.lan.start='100'; uci set dhcp.lan.limit='150'; uci set dhcp.lan.leasetime='12h'

# --- firewall: put wwan_etnder in the existing wan zone (masq already on)
WANZ=$(uci show firewall | sed -n "s/^firewall\.\(@zone\[[0-9]\]\)\.name='wan'$/\1/p")
uci del_list firewall.$WANZ.network='wwan_etnder' 2>/dev/null || true
uci add_list firewall.$WANZ.network='wwan_etnder'

uci changes | grep -v '\.key='
uci commit
/etc/init.d/system reload
wifi down; sleep 2; wifi up
/etc/init.d/network reload
/etc/init.d/firewall restart
echo CLONE_APPLIED
