#!/bin/sh
# Runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# SQM (cake) on the Airtel uplink to fix bufferbloat (loaded latency 163 ms).
# Airtel plan 40 Mbps; measured ~38 down / ~42 up -> shape a little below that.
set -e
mkdir -p /etc/config/backup_pre_sqm
[ -f /etc/config/sqm ] && cp /etc/config/sqm /etc/config/backup_pre_sqm/sqm || touch /etc/config/backup_pre_sqm/no_sqm_before

apk update >/dev/null
apk add sqm-scripts luci-app-sqm          # pulls kmod-sched-cake

# Single queue on the uplink device (phy0-sta0 = Wi-Fi client to <UPLINK_SSID>)
while uci -q delete sqm.@queue[0]; do :; done
uci add sqm queue >/dev/null
uci set sqm.@queue[-1].enabled='1'
uci set sqm.@queue[-1].interface='phy0-sta0'
uci set sqm.@queue[-1].download='34000'     # kbit/s (~90% of measured download)
uci set sqm.@queue[-1].upload='36000'       # kbit/s (~90% of measured upload)
uci set sqm.@queue[-1].qdisc='cake'
uci set sqm.@queue[-1].script='piece_of_cake.qos'
uci set sqm.@queue[-1].linklayer='none'
uci set sqm.@queue[-1].debug_logging='0'
uci set sqm.@queue[-1].verbosity='5'
uci commit sqm

/etc/init.d/sqm enable
/etc/init.d/sqm restart
sleep 3
tc qdisc show dev phy0-sta0 | head -3
echo SQM_INSTALLED
# Rollback: /etc/init.d/sqm stop; /etc/init.d/sqm disable   (or uci set sqm.@queue[0].enabled=0; uci commit sqm)
