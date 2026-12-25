# Extender 2: Qualcomm-based, unlocked, OpenWrt (SSH enabled)
Separate from the first extender (JioRouter AX6000 JIDU6J01, files in `G:\research\newWork\`).

## Discovery so far – 2026-12-10 (read-only)
Logs: `logs/discovery*.txt`, `logs/ssh_test_*.txt`
- Connected to the PC on **Ethernet 4** (cable)
- MAC **xx:xx:xx:xx:xx:xx**, IPv6 link-local `fe80::7ebf:77ff:fea1:8d08%5`, ULA `fda3:1e81:dfbf::1`
- Runs its own DHCP: **LAN IP 192.168.1.1/24** (gave the PC 192.168.1.117, domain `lan`, 12h lease)
- ⚠ **IP conflict:** the Airtel router is also 192.168.1.1 (MAC xx:xx:xx:xx:xx:xx) on the PC's Wi-Fi side
- Services: SSH (dropbear, port 22), LuCI (port 80), DNS (53). No HTTPS
- Clock reads 2026-10-10, so no NTP and probably no internet
- SSH with the PC key: denied (password required). `install_ssh_key.ps1` is for the user to run
- Host key saved in `known_hosts` (this folder)

## Next
1. User installs the SSH key → read-only discovery (model, Qualcomm SoC, OpenWrt version, radios, config)
2. Propose: fix the LAN IP conflict, choose a role (2nd extender / mesh / wired AP / etc.), with approval first

## Read-only discovery over SSH (key auth works) – log `logs/discovery_openwrt_20261210_174127.txt`
| Item | Value |
|---|---|
| Model | **JioRouter AX6000 JIDU6J11** (board jiorouter,ax6000-jidu6j11) |
| SoC | **Qualcomm IPQ9574** (4 cores, ARMv8). 2.4 GHz: built-in IPQ9574 radio. 5 GHz: **QCN9074** on PCIe. Driver: ath11k |
| Firmware | **OpenWrt SNAPSHOT** r35553+1410 (target qualcommbe/ipq95xx), kernel 6.18.55, apk. Dev build, no stable release for this target yet |
| RAM / storage | 445 MB RAM (+ swap), **174 MB free** overlay |
| Ports | lan1–lan4 + wan. **USB 3.0** (usb-storage, uas, usb-net/tethering, 4G-modem drivers installed) |
| Wi-Fi modes | managed (client), AP, monitor, **mesh point** (both radios) |
| Installed extras | kmod-wireguard, luci-app-firewall, luci-app-package-manager, wpad-basic-mbedtls |
| Config | **Factory defaults**: LAN 192.168.1.1/24 + DHCP, WAN dhcp (nothing connected → no internet), firewall default |
| Wi-Fi | ⚠ SSID **"OpenWrt" on 2.4 GHz (ch1 HE20) and 5 GHz (ch36 HE80), encryption NONE (open)**, tx power 30 dBm |
| Clock | 2026-10-10 (no internet, no NTP) |

### Risks found
1. **Open Wi-Fi.** Anyone nearby can join and reach LuCI/SSH (the root password still protects login).
2. **LAN 192.168.1.1 clashes with Airtel 192.168.1.1.** The PC now has two different 192.168.1.1 gateways.
3. SNAPSHOT firmware: kernel-module packages (kmod-*) may fail to install once the snapshot repo moves on. Prefer userspace packages or a sysupgrade to a newer snapshot or release later.

## Safety fix applied (user approved) – `safety_fix_remote.sh`, logs `logs/safety_fix_*`
- Wi-Fi: SSIDs **<LOCAL_SSID>_2G** (2.4 GHz ch1) / **<LOCAL_SSID>_5G** (5 GHz ch36), **WPA2-PSK CCMP**. The key was copied from extender 1's backup via stdin (never printed or logged)
- LAN: 192.168.1.1 → **192.168.3.1/24** (PC Ethernet now 192.168.3.117), so the Airtel conflict is gone
- Timezone IST. Backup: `/etc/config/backup_pre_safety/{wireless,network,system}`
- The PC still uses Wi-Fi (Airtel) for internet. Windows ignores the extender-2 gateway because it has no uplink

## Goal set by user: USB backup internet
To decide: the USB device type (Android/iPhone tethering, 4G stick, JioFi), the primary uplink to Airtel (WAN cable vs Wi-Fi client), and placement. Planned tool: mwan3 failover (userspace, so it should survive the SNAPSHOT limits). Needs internet on the router first to install packages.

## JioFi M2 unlock: web research (2026-12-10)
- No verified network-unlock method found for the **JioFi M2**. A community-modded firmware exists only for the **JioFi 3 (JMR540/541)** (XDA) and does not work on other generations
- Methods that change the IMEI are prohibited under India's Telecom Cyber Security Rules 2024 (DoT advisory)
- Jio offers no official unlock for JioFi (only a phone unlock for its pre-owned upgrade program)
- Decision basis: do not attempt the unlock. Use JioFi M2 + Jio SIM as backup, or an unlocked 4G USB dongle for an Airtel SIM
- User decision: **do not use the JioFi M2** for backup (2026-12-10).
- User decision: **no iPhone hotspot backup** either (battery concern). Backup internet is on hold unless a 4G dongle is bought.

## SPARE ROUTER SETUP – DONE (user approved, 2026-12-10)
Scripts: `spare_clone_remote.sh`, `spare_extras_remote.sh`. Logs: `logs/spare_*`. Guide: **`SPARE_SWAP_GUIDE.md`**
- Cloned from extender 1: 2.4 GHz uplink to <UPLINK_SSID> (ch 8 HE40), DHCP, wwan_etnder in the wan zone (NAT). SSIDs **<LOCAL_SSID>_2G/<LOCAL_SSID>_5G** (user chose names with "2"). <LOCAL_SSID> password and Airtel key taken from extender 1's backup via stdin (never printed). LAN kept at 192.168.3.1. Hostname OpenWrt-spare
- Verified: uplink 192.168.1.16, signal -12 dBm (next to Airtel). PC via spare LAN: 33.3 Mbps. DNS OK
- Clock synced (sysntpd restart) before apk, because a wrong clock breaks HTTPS
- adblock 4.5.11 + luci-app-adblock installed from the SNAPSHOT repo: 334,326 domains. SafeSearch only became active after a second `adblock restart`, because the first run could not fetch Google's supported_domains list. Verified: google and youtube → 216.239.38.120, doubleclick BLOCKED
- The extras script exited 1 after the adblock restart (set -e), before the watchdog step. The watchdog was then installed manually (md5 ce4dfa1e… matches). Cron is enabled and running
- Backup on the PC: `router_backup/spare_20261210_201309.tar.gz` (md5 526c3aff3685ff4c4cf2f6da3e85f5db, verified on both ends)
- Watchdog v2 (status LED) installed 2026-12-10 (md5 87911df5…). See ../PHASE4_6_REPAIR_VERIFY.md
