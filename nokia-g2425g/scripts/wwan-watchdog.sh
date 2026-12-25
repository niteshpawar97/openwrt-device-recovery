#!/bin/sh
# wwan-watchdog.sh
# Keeps the OpenWrt STA uplink (<UPLINK_SSID> on radio0 / phy0-sta0) alive.
# Checks connectivity every INTERVAL seconds. On repeated failure it escalates:
#   1st action  -> ifup wwan            (cheap: renew DHCP / re-bring-up)
#   next action -> wifi up radio0       (force STA re-association; blips 2.4G only)
# Only radio0 is touched, so 5 GHz (radio1) local clients are not disturbed.
# Logs to syslog (logread | grep wwan-watchdog).

UPLINK_IF="phy0-sta0"      # STA netdev (uplink to Airtel)
WWAN="wwan"                # network interface name
RADIO="radio0"             # radio hosting the STA
PING1="1.1.1.1"
PING2="8.8.8.8"
INTERVAL=30                # seconds between checks
FAIL_LIMIT=3               # consecutive fails before taking action
SETTLE=20                  # seconds to wait after an action
LOG_TAG="wwan-watchdog"

log() { logger -t "$LOG_TAG" "$1"; }

check_inet() {
    # 1) STA associated? (Access Point line shows a real BSSID)
    iwinfo "$UPLINK_IF" info 2>/dev/null | grep -qE 'Access Point: ([0-9A-Fa-f]{2}:){5}' || return 1
    # 2) default route present via the uplink?
    ip route 2>/dev/null | grep -q "default .*dev $UPLINK_IF" || return 1
    # 3) internet actually reachable through the uplink?
    ping -c1 -W2 -I "$UPLINK_IF" "$PING1" >/dev/null 2>&1 && return 0
    ping -c1 -W2 -I "$UPLINK_IF" "$PING2" >/dev/null 2>&1 && return 0
    return 1
}

fails=0
actions=0
log "started (if=$UPLINK_IF interval=${INTERVAL}s fail_limit=$FAIL_LIMIT)"

while :; do
    if check_inet; then
        [ "$fails" -gt 0 ] && log "uplink recovered"
        fails=0
        actions=0
    else
        fails=$((fails + 1))
        log "uplink down ($fails/$FAIL_LIMIT)"
        if [ "$fails" -ge "$FAIL_LIMIT" ]; then
            if [ "$actions" -lt 1 ]; then
                log "action: ifup $WWAN"
                ifup "$WWAN"
            else
                log "action: wifi up $RADIO (force re-associate)"
                wifi up "$RADIO" 2>/dev/null || wifi up
            fi
            actions=$((actions + 1))
            fails=0
            sleep "$SETTLE"
        fi
    fi
    sleep "$INTERVAL"
done
