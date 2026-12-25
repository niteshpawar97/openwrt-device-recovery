#!/bin/sh
# Runs ON the router. DO NOT RUN WITHOUT USER APPROVAL.
# Move the Airtel uplink from the 5 GHz radio (<UPLINK_SSID>_5G, -72 dBm, heavy tx failures)
# to the 2.4 GHz radio (<UPLINK_SSID>, -39 dBm). <LOCAL_SSID>_2G follows Airtel to ch 8; <LOCAL_SSID>_5G becomes AP-only.
# Safety: backup + auto-rollback after 4 min unless /tmp/keep_uplink exists (detached via start-stop-daemon).
set -e
BK=/etc/config/backup_pre_uplink24
mkdir -p $BK; cp /etc/config/wireless $BK/wireless
cat > /tmp/rollback_uplink.sh <<'RB'
#!/bin/sh
sleep 240
[ -f /tmp/keep_uplink ] && exit 0
cp /etc/config/backup_pre_uplink24/wireless /etc/config/wireless
wifi down; sleep 2; wifi up
sleep 20; ifup wwan_etnder
logger -t uplink24 "ROLLBACK APPLIED (no confirmation within 4 min)"
RB
chmod +x /tmp/rollback_uplink.sh; rm -f /tmp/keep_uplink
start-stop-daemon -S -b -x /bin/sh -- /tmp/rollback_uplink.sh
echo "BACKUP+WATCHDOG OK"

uci set wireless.wifinet3.device='radio0'
uci set wireless.wifinet3.ssid='<UPLINK_SSID>'
uci set wireless.radio0.channel='8'        # match Airtel 2.4 GHz channel
uci set wireless.radio0.htmode='HE40'      # Airtel uses 40 MHz on 2.4 GHz
uci changes wireless
uci commit wireless
wifi down; sleep 2; wifi up
echo APPLIED
