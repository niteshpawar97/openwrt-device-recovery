#!/bin/sh
# Runs ON the router (script body is sent first to /tmp/wwan-watchdog.sh by the installer).
# DO NOT RUN WITHOUT USER APPROVAL.
set -e
mkdir -p /etc/config/backup_pre_watchdog
[ -f /etc/crontabs/root ] && cp /etc/crontabs/root /etc/config/backup_pre_watchdog/crontab.root || touch /etc/config/backup_pre_watchdog/crontab.root.empty
cp /etc/sysupgrade.conf /etc/config/backup_pre_watchdog/sysupgrade.conf

cp /tmp/wwan-watchdog.sh /usr/bin/wwan-watchdog.sh
chmod 755 /usr/bin/wwan-watchdog.sh
mkdir -p /etc/crontabs; touch /etc/crontabs/root
grep -q wwan-watchdog /etc/crontabs/root || echo '*/2 * * * * /usr/bin/wwan-watchdog.sh' >> /etc/crontabs/root
grep -q wwan-watchdog /etc/sysupgrade.conf || echo '/usr/bin/wwan-watchdog.sh' >> /etc/sysupgrade.conf

/etc/init.d/cron enable
/etc/init.d/cron restart
echo "--- crontab"; cat /etc/crontabs/root
echo "--- dry run"; sh -n /usr/bin/wwan-watchdog.sh && echo SYNTAX_OK
/usr/bin/wwan-watchdog.sh; logread -e wwan-watchdog | tail -3
echo WATCHDOG_INSTALLED
