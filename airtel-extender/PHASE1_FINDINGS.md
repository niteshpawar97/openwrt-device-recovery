# Phase 1 – Windows Network Discovery: Findings
Date: 2026-12-10 · PC: NIKET · All tests read-only (nothing changed)

Logs: `logs/phase1_20261210_142908.txt`, `logs/phase1b_eth4_probe.txt`,
`logs/phase1c_lan_wifi_scan.txt`, `logs/phase1d_host_192.168.1.3.txt`
Script: `phase1_discovery.ps1`

## Interfaces
| Adapter | IP | Notes |
|---|---|---|
| Wi-Fi (Intel AX200) | 192.168.1.8 (DHCP) | Connected to **<UPLINK_SSID>_5G**, BSSID xx:xx:xx:xx:xx:xx, 5 GHz ch 36, WPA2-PSK/CCMP, RSSI -37. **Internet works** (ping 1.1.1.1 OK, DNS OK). |
| Ethernet 4 (Realtek 2.5G) | 192.168.225.2 **static**, GW 192.168.225.1 | Link UP 1 Gbps full duplex, but **no device answers**. Windows marks it "Unidentified network / NoTraffic". |
| Local Area Connection* 12 | 192.168.137.1 | Windows Mobile Hotspot / ICS, not involved |
| vEthernet (Default Switch) | 172.27.144.1 | Hyper-V, not involved |

## Airtel AirFiber (192.168.1.1)
- MAC xx:xx:xx:xx:xx:xx, DHCP server for 192.168.1.0/24, DNS on :53, web UI on **HTTPS 443** (port 80 closed)
- Path: 192.168.1.1 → 10.240.15.235 (Airtel CGNAT) → 182.71.x (Airtel backbone)
- Only **one SSID visible from the PC: <UPLINK_SSID>_5G (5 GHz)**. No 2.4 GHz Airtel SSID and no extender SSID visible (Windows scan list may be cached)

## Hosts on Airtel LAN (ping sweep)
| IP | MAC | Ports | Assessment |
|---|---|---|---|
| .1 | xx:xx:xx:xx:xx:xx | 53, 443 | Airtel router |
| .2 | xx:xx:xx:xx:xx:xx (randomized) | none | Phone |
| .3 | xx:xx:xx:xx:xx:xx | 80, 443, 8080 | Windows PC running XAMPP (Apache/PHP), **not OpenWrt**. Note: it serves an open directory listing |
| .8 | this PC | | |
| .9 | xx:xx:xx:xx:xx:xx | none (22/53/80/443 closed) | Unknown, TTL 64. Probably a phone/IoT device. Not proven to be OpenWrt |

→ **The OpenWrt router was NOT found on the Airtel network** (no host with LuCI or SSH).

## OpenWrt reachability via Ethernet 4
- ping 192.168.225.1: 100 % loss
- ARP for 192.168.225.1: **Incomplete** (no device on the wire claims that IP)
- IPv6 all-nodes multicast `ff02::1%5`: **no reply** (OpenWrt normally answers this whatever its IPv4 subnet is)
- TCP 22/23/53/80/443 on 192.168.225.1: all fail

## Conclusions so far
1. **Interface connected to OpenWrt:** probably Ethernet 4 (link is up), but the device on the other end is **completely silent**, even at layer 2/IPv6.
2. **192.168.225.1 is not reachable.** Nothing on the cable owns that IP. 192.168.225.x is the stock Jio subnet. The PC's static IP is likely a leftover from the old Jio setup.
3. **LuCI/SSH:** not found at any address tested.
4. **Mode:** cannot be determined yet. No OpenWrt client was seen on the Airtel subnet, so it is not currently associated as a relay/client, or its firewall hides it.
5. **Conflicts:**
   - Stale **persistent default route** 0.0.0.0 → 192.168.225.1 on the PC. It is harmless for now because its metric (281) is worse than Wi-Fi's (30).
   - **Suspected (unverified):** if OpenWrt's LAN is the default 192.168.1.1, it clashes with Airtel's 192.168.1.0/24. Its upstream Wi-Fi client would then break. This is a common failure after switching ISPs.
6. A silent device with link up suggests one of these: the cable is in the router's **WAN** port, or the device is hung or boot-looping, or it is on a subnet and has IPv6 disabled.

## Blocked on
- No admin shell, so no passive packet capture (pktmon) on Ethernet 4
- Need physical info or permission for a reversible PC network change (see next steps)

## Update 14:47 – Ethernet 4 switched to DHCP (user approved)
- Backup: `backup_eth4_20261210_144425.json` · Log: `logs/eth4_dhcp_20261210_144425.txt`
- Rollback script: `eth4_rollback_static.ps1` (restores static 192.168.225.2/24 with GW .1; run as admin)
- Result: **no DHCP lease** (got APIPA 169.254.14.165), still **no IPv6 reply** on ff02::1
- Conclusion: the device on the Ethernet cable runs no DHCP server and sends nothing at L2/IPv6. That means one of these:
  (a) the cable is in the router's WAN port, (b) the router is hung or boot-looping, or (c) the cable goes to some other device or switch.
- Ethernet 4 left on DHCP for now. It is harmless, and it will pick up an address automatically once the router's LAN answers.

## Update – after router power-cycle (user rebooted the router)
- Log: `logs/recheck_eth4_*.txt` · Script: `recheck_eth4.ps1`
- Ethernet 4 link is still UP at 1 Gbps. **Still no DHCP** ("unable to contact your DHCP server"), still APIPA 169.254.14.165
- ff02::1 gets no reply. 192.168.225.1, 192.168.29.1, 192.168.31.1, 192.168.0.1 and 10.0.0.1 all time out
- Airtel subnet: one new host, .6 (xx:xx:xx:xx:xx:xx, a randomized MAC, so a phone). **Still no OpenWrt device on Airtel**
- The reboot changed nothing. The device on the cable is still completely silent, so a physical cause (port, cable or hardware) is now most likely

## Update – cable moved to LAN1: OPENWRT FOUND
- Logs: `logs/recheck_eth4_*.txt`, `logs/phase1e_router_192.168.2.1.txt`, `logs/phase1f_ssh_test.txt`
- **OpenWrt LAN IP = 192.168.2.1**, MAC xx:xx:xx:xx:xx:xx, IPv6 link-local fe80::a4f:66ff:fe43:68cc%5
- Open ports: 22 (dropbear SSH), 53 (DNS), 80 (LuCI redirect page), 443
- So **the cable was in the wrong port (WAN) before.** That is the root cause of "can't reach LuCI"
- LAN subnet 192.168.2.0/24 → **no subnet conflict** with Airtel 192.168.1.0/24
- **No DHCP lease on LAN1.** The LAN DHCP server looks disabled, or is not answering. To be checked in Phase 2
- Router clock reads **2026-10-28** (today is 2026-12-10), so NTP has not synced and the router most likely **has no upstream internet**
- Another L2 neighbor, fe80::c5d:89b7:5913:d15b (xx:xx:xx:xx:xx:xx, randomized MAC), is probably a client on the extender Wi-Fi
- SSH: a password is required. The PC's key `~/.ssh/id_ed25519.pub` is not authorized on the router. Host key saved to `known_hosts`
- Phase 1 status: the router is identified and reachable. Next is Phase 2 over SSH, which needs the user to authorize the key
