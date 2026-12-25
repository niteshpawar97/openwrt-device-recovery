#!/bin/sh
# Configure Nokia G-2425G (OpenWrt) as a routed wireless extender:
#  - radio0 (2.4G) STA uplink -> <UPLINK_SSID>  (internet, NAT via wan zone)
#  - radio0 (2.4G) AP  -> <LOCAL_SSID>      (local)
#  - radio1 (5G)   AP  -> <LOCAL_SSID>_5G   (local)
# LAN stays 192.168.4.1/24 with DHCP for local devices (double-NAT, fine for extender).
set -e

UPLINK_SSID='<UPLINK_SSID>'
UPLINK_KEY='<UPLINK_WIFI_PASSWORD>'
LOCAL_SSID='<LOCAL_SSID>'
LOCAL_KEY='<LOCAL_WIFI_PASSWORD>'

# --- remove the temporary scan/default APs ---
uci -q delete wireless.default_radio0 || true
uci -q delete wireless.default_radio1 || true
uci -q delete wireless.wwan || true
uci -q delete wireless.ap24 || true
uci -q delete wireless.ap5  || true

# --- radios ---
uci set wireless.radio0.disabled='0'
uci set wireless.radio0.country='IN'
uci set wireless.radio0.channel='auto'   # follows the uplink AP's channel
uci set wireless.radio0.htmode='HT20'
uci set wireless.radio1.disabled='0'
uci set wireless.radio1.country='IN'
uci set wireless.radio1.channel='36'
uci set wireless.radio1.htmode='VHT80'

# --- uplink STA on 2.4G ---
uci set wireless.wwan='wifi-iface'
uci set wireless.wwan.device='radio0'
uci set wireless.wwan.mode='sta'
uci set wireless.wwan.ssid="$UPLINK_SSID"
uci set wireless.wwan.encryption='psk2'
uci set wireless.wwan.key="$UPLINK_KEY"
uci set wireless.wwan.network='wwan'

# --- local 2.4G AP ---
uci set wireless.ap24='wifi-iface'
uci set wireless.ap24.device='radio0'
uci set wireless.ap24.mode='ap'
uci set wireless.ap24.ssid="$LOCAL_SSID"
uci set wireless.ap24.encryption='psk2'
uci set wireless.ap24.key="$LOCAL_KEY"
uci set wireless.ap24.network='lan'

# --- local 5G AP ---
uci set wireless.ap5='wifi-iface'
uci set wireless.ap5.device='radio1'
uci set wireless.ap5.mode='ap'
uci set wireless.ap5.ssid="${LOCAL_SSID}_5G"
uci set wireless.ap5.encryption='psk2'
uci set wireless.ap5.key="$LOCAL_KEY"
uci set wireless.ap5.network='lan'

uci commit wireless

# --- wwan network (DHCP client from Airtel) ---
uci set network.wwan='interface'
uci set network.wwan.proto='dhcp'
uci commit network

# --- firewall: put wwan in the wan zone (masquerade) ---
WANZONE=""
i=0
while uci -q get firewall.@zone[$i] >/dev/null 2>&1; do
  if [ "$(uci -q get firewall.@zone[$i].name)" = "wan" ]; then WANZONE=$i; break; fi
  i=$((i+1))
done
if [ -n "$WANZONE" ]; then
  uci -q del_list firewall.@zone[$WANZONE].network='wwan' || true
  uci add_list firewall.@zone[$WANZONE].network='wwan'
  uci commit firewall
  echo "added wwan to firewall wan zone index $WANZONE"
else
  echo "WARN: wan zone not found"
fi

echo "applying..."
wifi reload >/dev/null 2>&1 || true
/etc/init.d/network reload >/dev/null 2>&1 || true
/etc/init.d/firewall reload >/dev/null 2>&1 || true
echo "DONE"
