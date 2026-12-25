# Phase 2 & 3 – OpenWrt Discovery and Diagnosis
Date: 2026-12-10 · All read-only. Logs: `logs/phase2_openwrt_20261210_150655.txt`, `logs/phase3_checks_*.txt`, `logs/phase3_scan_*.txt`

## Device
- **JioRouter AX6000 JIDU6J01** (board jiorouter,ax6000-jidu6j01), MediaTek MT7986 (Filogic), ARMv8
- **OpenWrt 25.12.6** r33311, kernel 6.12.112, package manager `apk`
- Radios: radio0 = 2.4 GHz (phy0), radio1 = 5 GHz (phy1). Both support AP, managed (client), mesh, AP/VLAN
- Packages: relayd + luci-proto-relay, wpad-basic-mbedtls, adblock
- Management: LAN `br-lan` = 192.168.2.1/24 (ports lan1–lan4 and both APs). SSH key auth now works

## Current config (relay / pseudo-bridge mode)
| Item | Value | Status |
|---|---|---|
| Upstream client `wifinet3` | radio1 (5 GHz), SSID **`<UPLINK_SSID>`**, psk2 | ❌ **not associated** (phy1-sta0 NO-CARRIER) |
| Upstream interface `wwan_etnder` | **static 192.168.1.8**/24, gw 192.168.1.1, dns 192.168.1.1, 1.1.1.1 | ⚠ IP **conflicts** with PC's Wi-Fi lease (192.168.1.8 from Airtel DHCP) |
| `bridge_wifi_lan` | proto relay (relayd) lan ↔ wwan_etnder | running, but upstream is down |
| LAN DHCP | `dhcp.lan.ignore=1` (disabled) | Expected in relay mode, but leaves clients with no IP when upstream is down |
| Firewall | one zone `lan` covering lan + wwan_etnder, no wan zone, no NAT | Matches the relayd docs |
| AP radio0 (2.4 GHz) | SSID **<LOCAL_SSID>_5G**, ch 1, psk2 | up, 1 client (de:98:be:…) reconnecting every ~60 s (no IP) |
| AP radio1 (5 GHz) | SSID **<LOCAL_SSID>_2G**, ch 36 | ❌ **DOWN** because the STA on the same radio is not connected |
| Clock | 2026-10-28 | no NTP, so no internet |
| Router pings 192.168.1.1 / 1.1.1.1 / DNS | 100 % loss / timeout | ❌ |

Note: the SSID names are swapped (<LOCAL_SSID>_5G is really 2.4 GHz, <LOCAL_SSID>_2G is really 5 GHz). Left unchanged on purpose.

## What the Airtel AirFiber broadcasts (scan from the router)
| SSID | BSSID | Band / ch | Signal at router | Security |
|---|---|---|---|---|
| **<UPLINK_SSID>** | xx:xx:xx:xx:xx:xx | **2.4 GHz** ch 8 | -72 dBm | WPA2-PSK CCMP |
| **<UPLINK_SSID>_5G** | xx:xx:xx:xx:xx:xx | **5 GHz** ch 36 | **-17 dBm** (very strong) | WPA2-PSK CCMP |
| hidden | xx:xx:xx:xx:xx:xx | 5 GHz ch 36 | -18 dBm | (Airtel internal/mesh) |

Password check: the router's stored key **MATCHES** the PC's saved `<UPLINK_SSID>_5G` password (compared by hash; never printed).

## Root cause
1. **Primary:** the upstream client is on the **5 GHz radio** but looks for SSID **`<UPLINK_SSID>`**. Airtel uses that SSID only on **2.4 GHz**. On 5 GHz it broadcasts **`<UPLINK_SSID>_5G`**. The radio can never find the SSID, so it never associates.
   Knock-on effects: no upstream → relayd has nothing to bridge → clients get no DHCP (LAN DHCP is disabled) → no internet. The 5 GHz AP (<LOCAL_SSID>_2G) also stays down, because on mt76 an AP sharing a radio with a disconnected STA does not come up.
2. **Secondary:** `wwan_etnder` is **statically 192.168.1.8**. Airtel's DHCP has already given 192.168.1.8 to the PC's Wi-Fi, which would cause an **IP conflict** as soon as the link comes up.
3. **Design weakness:** relayd mode with LAN DHCP off means that whenever upstream fails, clients get no IP and the management IP is only reachable with a manual static IP. That is why "LuCI not reachable" kept happening (plus the cable being in the WAN port).

Ruled out: WPA3 mismatch (Airtel is WPA2-PSK and the router uses psk2), wrong password (matches), weak signal on 5 GHz (-17 dBm), subnet conflict between LAN (192.168.2.0/24) and Airtel (192.168.1.0/24).
