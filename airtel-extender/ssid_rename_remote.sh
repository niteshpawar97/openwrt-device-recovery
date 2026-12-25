#!/bin/sh
# Runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# Fix swapped SSID names: radio0 = 2.4 GHz -> <LOCAL_SSID>_2G, radio1 = 5 GHz -> <LOCAL_SSID>_5G.
# Passwords, encryption, channels unchanged. Upstream (wifinet3) untouched.
set -e
mkdir -p /etc/config/backup_pre_ssid_rename
cp /etc/config/wireless /etc/config/backup_pre_ssid_rename/wireless
echo "BEFORE: radio0($(uci get wireless.radio0.band))=$(uci get wireless.default_radio0.ssid)  radio1($(uci get wireless.radio1.band))=$(uci get wireless.default_radio1.ssid)"
[ "$(uci get wireless.radio0.band)" = "2g" ] && [ "$(uci get wireless.radio1.band)" = "5g" ] || { echo "BAND MISMATCH - aborting"; exit 1; }
uci set wireless.default_radio0.ssid='<LOCAL_SSID>_2G'
uci set wireless.default_radio1.ssid='<LOCAL_SSID>_5G'
uci changes wireless
uci commit wireless
wifi reload
sleep 8
iwinfo | grep -E 'ESSID|Channel'
echo SSID_RENAMED
# Rollback: cp /etc/config/backup_pre_ssid_rename/wireless /etc/config/wireless && wifi reload
