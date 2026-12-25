#!/bin/sh
# Runs ON extender 2 once it has internet. DO NOT RUN WITHOUT USER APPROVAL.
# Same extras as extender 1: adblock (SafeSearch ON) + uplink watchdog. The watchdog script is uploaded to /tmp first.
set -e
apk update >/dev/null
apk add adblock luci-app-adblock || echo "ADBLOCK_INSTALL_FAILED (snapshot repo?)"
if [ -f /etc/config/adblock ]; then
  uci set adblock.global.adb_enabled='1'
  uci set adblock.global.adb_safesearch='1'
  uci -q delete adblock.global.adb_feed || true
  for f in adguard adguard_tracking certpl; do uci add_list adblock.global.adb_feed="$f"; done
  uci -q delete adblock.global.adb_trigger || true
  uci add_list adblock.global.adb_trigger='wwan_etnder'
  uci set adblock.global.adb_triggerdelay='10'
  uci commit adblock
  /etc/init.d/adblock enable; /etc/init.d/adblock restart
fi
cp /tmp/wwan-watchdog.sh /usr/bin/wwan-watchdog.sh; chmod 755 /usr/bin/wwan-watchdog.sh
mkdir -p /etc/crontabs; touch /etc/crontabs/root
grep -q wwan-watchdog /etc/crontabs/root || echo '*/2 * * * * /usr/bin/wwan-watchdog.sh' >> /etc/crontabs/root
grep -q wwan-watchdog /etc/sysupgrade.conf || echo '/usr/bin/wwan-watchdog.sh' >> /etc/sysupgrade.conf
/etc/init.d/cron enable; /etc/init.d/cron restart
echo EXTRAS_DONE
