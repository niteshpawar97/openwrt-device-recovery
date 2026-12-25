#!/bin/sh
# Runs ON extender 2. Reads the Wi-Fi key as the FIRST LINE of stdin (never printed/logged).
# 1) WPA2 on both radios, SSIDs <LOCAL_SSID>_2G / <LOCAL_SSID>_5G   2) LAN 192.168.1.1 -> 192.168.3.1   3) IST timezone
set -e
IFS= read -r K
[ ${#K} -ge 8 ] || { echo "KEY_MISSING_OR_SHORT - aborting"; exit 1; }
BK=/etc/config/backup_pre_safety
mkdir -p $BK; cp /etc/config/wireless /etc/config/network /etc/config/system $BK/

uci set wireless.default_radio0.ssid='<LOCAL_SSID>_2G'
uci set wireless.default_radio0.encryption='psk2+ccmp'
uci set wireless.default_radio0.key="$K"
uci set wireless.default_radio1.ssid='<LOCAL_SSID>_5G'
uci set wireless.default_radio1.encryption='psk2+ccmp'
uci set wireless.default_radio1.key="$K"
K=""
uci set network.lan.ipaddr='192.168.3.1/24'
uci set system.@system[0].zonename='Asia/Kolkata'
uci set system.@system[0].timezone='IST-5:30'
uci changes | grep -v '\.key='
uci commit
/etc/init.d/system reload
wifi down; sleep 2; wifi up
/etc/init.d/network reload
sleep 8
echo "--- result"
iwinfo | grep -E 'ESSID|Encryption|Channel:'
ip addr show br-lan | grep 'inet '
date
echo SAFETY_FIX_DONE
