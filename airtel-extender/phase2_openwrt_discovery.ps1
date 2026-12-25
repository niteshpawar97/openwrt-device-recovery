# Phase 2 - OpenWrt read-only discovery over SSH (changes nothing on the router)
# Wi-Fi keys are masked before saving to log.
$r   = "root@fe80::a4f:66ff:fe43:68cc%5"
$kh  = "G:/research/newWork/known_hosts"
$log = "G:\research\newWork\logs\phase2_openwrt_$(Get-Date -Format yyyyMMdd_HHmmss).txt"
$cmd = @'
for c in "ubus call system board" "cat /etc/openwrt_release" "date; uptime" "ip addr" "ip route" "ip -6 route" "cat /tmp/resolv.conf.d/resolv.conf.auto 2>/dev/null; cat /etc/resolv.conf" \
  "iw dev" "iwinfo" "iw phy | grep -A12 'Supported interface modes'" "wifi status" \
  "uci show network" "uci show wireless" "uci show dhcp" "uci show firewall" \
  "opkg list-installed 2>/dev/null | grep -Ei 'relayd|travelmate|wpad|hostapd|luci-proto-relay|wireguard|tailscale'" \
  "ping -c3 -W2 192.168.1.1" "ping -c3 -W2 1.1.1.1" "nslookup google.com" \
  "logread | tail -n 150" "dmesg | tail -n 80"; do
  echo; echo "===== $c ====="; sh -c "$c" 2>&1
done | sed -E "s/(\.key=')[^']*'/\1***MASKED***'/; s/(key=)[^ ]+/\1***MASKED***/"
'@
($cmd -replace "`r","") | ssh -o BatchMode=yes -o ConnectTimeout=8 -o UserKnownHostsFile=$kh $r "sh -s" 2>&1 | Tee-Object $log
"Saved: $log"
