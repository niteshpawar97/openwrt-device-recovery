#!/bin/sh
# Runs ON the router (read-only): upstream signal/stability after moving the extender.
date; uptime
echo "--- upstream link (phy1-sta0 -> <UPLINK_SSID>_5G)"
iw dev phy1-sta0 link | grep -E 'Connected|SSID|freq|signal|tx bitrate|rx bitrate'
echo "--- upstream station stats"
iw dev phy1-sta0 station dump | grep -E 'signal:|signal avg|tx retries|tx failed|connected time|beacon loss'
echo "--- 10 signal samples (1s apart)"
for i in 1 2 3 4 5 6 7 8 9 10; do iw dev phy1-sta0 link | awk '/signal/{printf "%s ", $2}'; sleep 1; done; echo
echo "--- what the router sees of Airtel (both bands)"
iwinfo phy0-ap0 scan 2>/dev/null | grep -B1 -A3 '<UPLINK_SSID>"' | grep -E 'ESSID|Signal|Channel'
echo "--- connect/disconnect events since boot"
logread | grep -E 'phy1-sta0: CTRL-EVENT-(CONNECTED|DISCONNECTED)' | tail -8
echo "--- internet from router"
ping -c5 -W2 1.1.1.1 | tail -2
echo "--- clients"
for i in phy0-ap0 phy1-ap0; do echo "$i:"; iw dev $i station dump | grep -E 'Station|signal:'; done
cat /tmp/dhcp.leases
