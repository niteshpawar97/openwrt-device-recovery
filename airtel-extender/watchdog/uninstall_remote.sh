#!/bin/sh
# Runs ON the router: removes the watchdog completely.
sed -i '/wwan-watchdog/d' /etc/crontabs/root
sed -i '/wwan-watchdog/d' /etc/sysupgrade.conf
rm -f /usr/bin/wwan-watchdog.sh /tmp/wwan-watchdog.*
/etc/init.d/cron restart
echo WATCHDOG_REMOVED
