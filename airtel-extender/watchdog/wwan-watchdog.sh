#!/bin/sh
# /usr/bin/wwan-watchdog.sh  (v2: + internet status LED)  -  runs ON the OpenWrt router from cron every 2 minutes.
# Purpose: recover the Airtel uplink (wwan_etnder / phy0-sta0, 2.4 GHz) when it is associated but has
# no IP / no connectivity (seen after power cuts with weak -70 dBm signal), and sync the clock.
# LED (if the router has green/red/blue *status* LEDs):
#   BLUE  = just booted, checking          GREEN = internet OK
#   RED   = not connected to Airtel        RED blinking = connected to Airtel but no internet (Airtel side problem)
# Touches nothing in /etc/config. Logs to syslog: logread -e wwan-watchdog

IFACE=wwan_etnder
DEV=phy0-sta0
STATE=/tmp/wwan-watchdog.fail     # consecutive failed checks
NTPFLAG=/tmp/wwan-watchdog.ntpok  # set once clock has been synced this boot
log() { logger -t wwan-watchdog "$*"; }

# ---- LED helpers (auto-detect; silently skipped if the LEDs don't exist)
ledpath() { for p in /sys/class/leds/*$1*status* /sys/class/leds/*status*$1*; do [ -d "$p" ] && { echo "$p"; return; }; done; }
LG=$(ledpath green); LR=$(ledpath red); LB=$(ledpath blue)
led_set() { # $1=path $2=on|off|blink
  [ -n "$1" ] || return 0
  case "$2" in
    on)    echo none > "$1/trigger"; cat "$1/max_brightness" > "$1/brightness" ;;
    off)   echo none > "$1/trigger"; echo 0 > "$1/brightness" ;;
    blink) echo timer > "$1/trigger" 2>/dev/null; echo 500 > "$1/delay_on" 2>/dev/null; echo 500 > "$1/delay_off" 2>/dev/null ;;
  esac
}
led() { # green | red | redblink | blue
  case "$1" in
    green)    led_set "$LR" off; led_set "$LB" off; led_set "$LG" on ;;
    red)      led_set "$LG" off; led_set "$LB" off; led_set "$LR" on ;;
    redblink) led_set "$LG" off; led_set "$LB" off; led_set "$LR" blink ;;
    blue)     led_set "$LG" off; led_set "$LR" off; led_set "$LB" on ;;
  esac
}

# Do nothing in the first 3 minutes after boot (let netifd/udhcpc try normally) - show BLUE meanwhile
up=$(cut -d. -f1 /proc/uptime); [ "$up" -lt 180 ] && { led blue; exit 0; }

ip=$(ip -4 -o addr show dev $DEV 2>/dev/null | awk '{print $4}')
gw=$(ip route show default dev $DEV 2>/dev/null | awk '{print $3; exit}')

ok=0; inet=0
if [ -n "$ip" ] && [ -n "$gw" ]; then
  ping -c2 -W3 -I $DEV 1.1.1.1 >/dev/null 2>&1 || ping -c2 -W3 -I $DEV 8.8.8.8 >/dev/null 2>&1 && inet=1
  if [ "$inet" = 1 ] || ping -c2 -W2 -I $DEV "$gw" >/dev/null 2>&1; then ok=1; fi
fi

# LED: green = internet; red blink = Airtel reachable but no internet; red = no link/IP to Airtel
if [ "$inet" = 1 ]; then led green; elif [ "$ok" = 1 ]; then led redblink; else led red; fi

if [ "$ok" = 1 ]; then
  rm -f $STATE
  if [ "$inet" = 1 ] && [ ! -f $NTPFLAG ]; then
    /etc/init.d/sysntpd restart && touch $NTPFLAG && log "uplink OK ($ip), NTP restarted to sync clock"
  fi
  exit 0
fi

n=$(( $(cat $STATE 2>/dev/null || echo 0) + 1 )); echo $n > $STATE
reason="no IP"; [ -n "$ip" ] && reason="IP $ip but gateway/internet unreachable"

# No IP -> act immediately. Has IP but no ping -> act after 2 consecutive failed checks (~4 min).
if [ -z "$ip" ] || [ "$n" -ge 2 ]; then
  log "uplink down ($reason, fail #$n) -> ifup $IFACE"
  ifup $IFACE
  rm -f $NTPFLAG
  # After 5 failed recoveries in a row (~10+ min) also reload Wi-Fi once, then reset counter
  if [ "$n" -ge 5 ]; then log "still down after $n checks -> wifi reload"; wifi reload; echo 0 > $STATE; fi
else
  log "uplink check failed ($reason, fail #$n), waiting one more cycle"
fi
