# Phase 4–6 – Repair & Verification
Date: 2026-12-10 · Approved by user before execution

## Applied (script `phase4_repair_remote.sh`, log `logs/phase4_repair_*.txt`)
Mode: **wireless client (5 GHz) + routed NAT**
- `wireless.wifinet3.ssid`: `<UPLINK_SSID>` → **`<UPLINK_SSID>_5G`**
- `network.wwan_etnder`: static 192.168.1.8 → **DHCP** (got 192.168.1.10, so no conflict)
- `network.bridge_wifi_lan` (relayd) removed. relayd is no longer running (the package is still installed)
- `dhcp.lan`: DHCP server **enabled** (192.168.2.100–249, 12h)
- Firewall: `lan` zone = lan only. New `wan` zone (wwan_etnder, input/forward REJECT, masq, mtu_fix), forwarding lan→wan, rules Allow-DHCP-Renew and Allow-Ping
- Unchanged: LAN IP 192.168.2.1, extender SSIDs/passwords (<LOCAL_SSID>_5G on 2.4 GHz, <LOCAL_SSID>_2G on 5 GHz), SSH, LuCI
- After the repair: sysntpd restarted (no config change) and the clock synced

## Backups / rollback
- On the router: `/etc/config/backup_pre_airtel/{network,wireless,dhcp,firewall}` (persistent)
- On the PC: `router_backup/backup_pre_airtel.tar.gz` (full `sysupgrade -b` config backup)
- Rollback: `phase4_rollback_remote.sh` (run over SSH), or restore the tar.gz via LuCI > System > Backup/Flash > Restore
- PC Ethernet: `backup_eth4_20261210_144425.json`, `eth4_rollback_static.ps1`
- Note: the 5-minute auto-rollback watchdog did not survive the network restart. That made no difference, because the config worked and was then marked keep (`/tmp/keep_config`). Next time, start the watchdog with `start-stop-daemon`/`setsid`.

## Verification (logs `phase4_verify_*`, `phase6_*`)
| # | Check | Result |
|---|---|---|
| 1 | Management panel | ✅ http://192.168.2.1 → LuCI login page (HTTP 403 with login form, which is normal). SSH by key works |
| 2 | OpenWrt ↔ Airtel | ✅ associated to xx:xx:xx:xx:xx:xx `<UPLINK_SSID>_5G`, ch 36, 160 MHz, -18 dBm, 1921 Mbit/s |
| 3 | Association stable | ✅ one CONNECTED event, no disconnects since the repair (short window; recheck later) |
| 4 | DHCP | ✅ PC Ethernet got 192.168.2.117, gw/DNS 192.168.2.1 |
| 5 | DNS | ✅ nslookup google.com via 192.168.2.1 and on the router |
| 6 | Internet | ✅ router and PC (from 192.168.2.117) ping 1.1.1.1 at ~46 ms. tracert: 192.168.2.1 → 192.168.1.1 → Airtel |
| 7 | Clients get valid IPs | ✅ wired PC 192.168.2.117 and iPhone on <LOCAL_SSID>_5G 192.168.2.132 |
| 8 | Internet over extended Wi-Fi | ✅ iPhone on <LOCAL_SSID>_5G (2.4 GHz), signal -11 dBm, 229 Mbit/s, connected 132 s with no drop (it used to drop every ~60 s), ~1 MB of traffic, 87 active connections through NAT (log `phase6_phone_test_*`) |
| – | NTP | ✅ synced after sysntpd restart |

## Notes / optional follow-ups
- PC now has two default routes: Ethernet 4 (via the extender) and Wi-Fi (Airtel direct). Windows prefers Ethernet (lower interface metric). Both work.
- Router timezone is UTC. Optional: set Asia/Kolkata.
- SSID labels are swapped (<LOCAL_SSID>_5G is 2.4 GHz). They were left as they are, per the requirement to keep the SSIDs.
- Wi-Fi passwords were visible in this session's logs (now masked). Consider rotating them.
- 192.168.1.3 (another PC) serves an open Apache directory listing on the LAN.
- Phase 7 (WireGuard/Tailscale remote management) not started yet. It is optional.

## Final status – 2026-12-10
✅ **User confirmed: internet works on the phone over <LOCAL_SSID>_5G.** All Phase 6 checks passed. Project complete.
Optional and not done: move the extender to a midpoint location, set timezone to IST, Phase 7 remote management, rotate Wi-Fi passwords.

## Placement test – extender moved to a new location
Logs: `logs/placement_*`
- Upstream signal at the new spot: **-70/-71 dBm** (weak). Target is -60 to -65.
- After boot the router associated with Airtel, but **DHCP on wwan_etnder hung** (udhcpc kept sending discover and got no offer for about 5 min). No IP and no default route, so no internet for clients. At first, rx bitrate was 6 Mbit/s and there were many tx failures.
- `ifup wwan_etnder` (no config change) → lease 192.168.1.10 within 4 s, rx/tx 864 Mbit/s.
- From the PC over <LOCAL_SSID>_2G (192.168.2.104): ping 1.1.1.1 20/20, avg 61 ms (37–95). DNS OK.
- Clock reset to Oct 28 again after the power cut (no RTC, and ntpd started before the upstream came up).
- Seen: PC Ethernet now gets 192.168.1.11 from Airtel. Extender lan1 link is up, so something is plugged into it (to be asked).
- Clients on the extender: iPhone, SetTopBox-0304 (5 GHz, -32 dBm), PC, plus one unknown device xx:xx:xx:xx:xx:xx.
- Recommendation: move the extender a bit closer to Airtel (≥ -65 dBm). Optional proposal: an upstream watchdog (cron) that runs `ifup wwan_etnder` if there is no IP, and restarts sysntpd once the upstream is up.
- LAN1 = Jio set-top box (user confirmed). Bridge table: port 1 (lan1) → xx:xx:xx:xx:xx:xx (192.168.2.216, sends no hostname) = STB Ethernet. "SetTopBox-0304" xx:xx:xx:xx:xx:xx (192.168.2.213) = most likely the same box's Wi-Fi interface (earlier it was 192.168.1.9 on Airtel Wi-Fi, then on <LOCAL_SSID>_2G). Not on Wi-Fi now. **No DHCP conflict.** The PC's 192.168.1.11 on Ethernet means the PC cable now goes to Airtel, not to the extender.

## SSID names corrected (user approved) – script `ssid_rename_remote.sh`, logs `ssid_rename_*`, `ap5g_*`
- radio0 (2.4 GHz): <LOCAL_SSID>_5G → **<LOCAL_SSID>_2G** · radio1 (5 GHz): <LOCAL_SSID>_2G → **<LOCAL_SSID>_5G**. Passwords unchanged.
- Backup: `/etc/config/backup_pre_ssid_rename/wireless`
- After the `wifi reload`, the 5 GHz AP stayed NO-CARRIER (hostapd said ENABLED, but no beacon: an mt76 live-reload quirk when an AP and a STA share the radio). `wifi down radio1; wifi up radio1` fixed it. <LOCAL_SSID>_5G is up on ch 36, the uplink kept 192.168.1.10, and internet is OK.
- Lesson: for wireless changes on radio1, do a full radio restart, not just `wifi reload`.

## Uplink moved to 2.4 GHz (user approved) – script `uplink_to_24g_remote.sh`, logs `uplink24_*`
Reason: the Airtel router is on the 1st floor and the extender is on the ground floor. The concrete slab attenuates 5 GHz badly (-72 dBm, ~38k tx failures in 16 min); 2.4 GHz measured -39 dBm.
- `wifinet3`: radio1/<UPLINK_SSID>_5G → **radio0 / <UPLINK_SSID>**. radio0: ch 1/HE20 → **ch 8 / HE40** (to match Airtel)
- Backup: `/etc/config/backup_pre_uplink24/wireless`. The auto-rollback (start-stop-daemon, 4 min) was cancelled after verification. `/tmp/keep_uplink` is set
- Result: phy0-sta0 → xx:xx:xx:xx:xx:xx, **-42/-48 dBm, HE-MCS 11, 286.7 Mbit/s**, IP 192.168.1.14. tx failures ~2 % (64 of 3343 in 30 s). Ping 1.1.1.1 10/10, avg 42 ms
- <LOCAL_SSID>_2G now on ch 8 HE40 (PC links at 310 Mbps, -57 dBm). <LOCAL_SSID>_5G is AP-only on ch 36 VHT80
- Watchdog script updated to DEV=phy0-sta0 (still NOT installed)
- Lesson: `pgrep -f <name>` inside an ssh command matches the ssh shell itself. Use a `[u]`-style pattern

## Watchdog installed (user approved) – `watchdog/`, logs `watchdog_install_*`
- `/usr/bin/wwan-watchdog.sh` (md5 ce4dfa1e…, matches the local copy). Cron `*/2 * * * *`, cron enabled and running. Listed in /etc/sysupgrade.conf
- Backup: `/etc/config/backup_pre_watchdog/` (crontab was empty before, plus sysupgrade.conf)
- First run: "uplink OK (192.168.1.14/24), NTP restarted to sync clock"
- First attempt failed harmlessly (`install` is not in busybox, so the script aborted after the backup). Fixed with cp+chmod
- Check activity: `logread -e wwan-watchdog`. Remove: `watchdog/uninstall_remote.sh`

## Phase 7 – Remote management: NOT done (user decision, 2026-12-10)
- Options evaluated: Tailscale (recommended; works behind Airtel CGNAT; no public port), ZeroTier, Chrome Remote Desktop to a home PC, Cloudflare Tunnel (conflicts with the "don't expose admin panel" rule). Port forwarding/DDNS cannot work because of CGNAT
- Pre-check: tailscale 1.106.4 and luci-app-tailscale-community are available. 102 MB overlay and 360 MB RAM free
- Scripts are ready but **not run**: `tailscale/install_remote.sh`, `tailscale/uninstall_remote.sh`. The user said it is not needed for now

## Adblock fixed (user approved, SafeSearch OFF) – `adblock_fix_remote.sh`, logs `adblock_*`
- Before: adblock was enabled but only `certpl` (a phishing list) had loaded. The AdGuard feeds had failed (rc 5, wrong clock). Ad domains still resolved
- Changes: adb_trigger `bridge_wifi_lan lan wwan_etnder` → `wwan_etnder`, adb_triggerdelay=10, **adb_safesearch=0**. Backup: `/etc/config/backup_pre_adblockfix/adblock`
- After: **334,049 domains** (adguard, adguard_tracking, certpl). doubleclick.net, googleadservices.com, pagead2.googlesyndication.com and adservice.google.com are BLOCKED. google, youtube, amazon and whatsapp resolve normally. ads.yahoo.com is not in the lists
- Limits: no blocking of YouTube in-video ads; devices using iCloud Private Relay or browser Secure DNS bypass the router's DNS
- LuCI: Services → Adblock (allowlist/blocklist, feeds)
- **Update: SafeSearch turned back ON at the user's request** (adb_safesearch=1; backup `adblock.before_safesearch_on`). Verified: www.google.com, www.youtube.com and m.youtube.com → 216.239.38.120 (Google forcesafesearch / YouTube restrict, strict). Bing redirect not verified. Ads still blocked (334,049 domains)

## Timezone set to IST (user request) – log `timezone_ist_*`
- system zonename UTC/GMT0 → **Asia/Kolkata / IST-5:30**. Router time 17:25 IST matches the PC. Backup: `/etc/config/backup_pre_timezone/system`

## Final backup – 2026-12-10
- `router_backup/backup_final_20261210_172951.tar.gz` (md5 36a0e08b…, verified on the router and the PC). Contains network, wireless, dhcp, firewall, adblock, system, crontab, watchdog script, authorized_keys. Restore steps: `router_backup/README.md`

## Speed check & SQM – 2026-12-10
- Airtel plan: **40 Mbps** (user). Measured: router ← Airtel 33–40 Mbps, PC via extender (<LOCAL_SSID>_2G, -67 dBm) 37–38 Mbps, so **the extender delivers the full plan speed**. Phone fast.com: 27 down / 42 up, unloaded 24 ms, loaded 163 ms (that phone "I2018" was at -77 dBm on 2.4 GHz)
- SQM (cake, 34/36 Mbit on phy0-sta0) was proposed to fix bufferbloat. **User declined.** Script ready but not run: `sqm_install_remote.sh`. Packages are available (sqm-scripts 1.7.2, luci-app-sqm, kmod-sched-cake)

## Internet status LED: watchdog v2 (user approved, both routers) – logs `logs/watchdog_v2_ext1_*`, `extender2/logs/watchdog_v2_*`
- `watchdog/wwan-watchdog.sh` v2 (md5 87911df5…). v1 is kept as `watchdog/wwan-watchdog.v1.sh` and as `/usr/bin/wwan-watchdog.sh.v1` on each router
- LED: BLUE = booting/checking (<3 min), GREEN = internet OK (1.1.1.1/8.8.8.8), RED = no link/IP to Airtel, RED blinking = Airtel reachable but no internet. Updated every 2 min by cron
- Tested all four states on extender 1 and on the spare. Both are now GREEN
- Extender 1 still has old uci LED rules (green heartbeat, blue netdev on the old phy1-sta0). They apply at boot or `system reload` and are overridden by the watchdog within ≤2 min. No config change made
- Note: router_backup/backup_final_*.tar.gz still contains v1. To restore v2, copy watchdog/wwan-watchdog.sh again
