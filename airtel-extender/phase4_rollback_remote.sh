#!/bin/sh
# Manual rollback – runs ON the router. Restores the 4 config files saved before the repair.
BK=/etc/config/backup_pre_airtel
[ -d $BK ] || { echo "NO BACKUP FOUND"; exit 1; }
for f in network wireless dhcp firewall; do cp $BK/$f /etc/config/$f; done
/etc/init.d/network restart; /etc/init.d/firewall restart; /etc/init.d/dnsmasq restart; wifi reload
echo ROLLBACK_DONE
