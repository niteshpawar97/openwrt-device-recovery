#!/bin/sh
# Runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# Make adblock actually block ads: reload feeds now that the clock is synced, and fix the trigger
# so lists are (re)downloaded whenever the Airtel uplink comes up (e.g. after a power cut).
# Optional arg: "nosafe" -> disable forced SafeSearch (Google/YouTube restricted mode).
set -e
mkdir -p /etc/config/backup_pre_adblockfix
cp /etc/config/adblock /etc/config/backup_pre_adblockfix/adblock

# trigger: 'bridge_wifi_lan' no longer exists after the repair -> reload on uplink (wwan_etnder) only
uci -q delete adblock.global.adb_trigger || true
uci add_list adblock.global.adb_trigger='wwan_etnder'
# start delay so the uplink/DNS are ready before downloading
uci set adblock.global.adb_triggerdelay='10'
[ "$1" = "nosafe" ] && uci set adblock.global.adb_safesearch='0'
uci changes adblock
uci commit adblock

/etc/init.d/adblock restart
sleep 40
/etc/init.d/adblock status | grep -E 'status|blocked_domains|active_feeds|last_run'
logread -e adblock | grep -E 'failed|loaded' | tail -5
echo ADBLOCK_FIXED
# Rollback: cp /etc/config/backup_pre_adblockfix/adblock /etc/config/adblock && /etc/init.d/adblock restart
