# Nokia G-2425G-A → OpenWrt + SSH — Phase 1 Findings

Started: 2026-12-11. Goal: install OpenWrt (with SSH) on the Nokia G-2425G-A GPON ONT.
Rules: back up before every change; no change without showing it and getting approval; no PC network change without permission.

## 1. Research (2026-12-11)

| Item | Finding |
|---|---|
| SoC | EcoNet EN7528 (MIPS), 256 MiB RAM, SPI-NAND MT29F2G01 |
| Official OpenWrt | Not supported (EN7528 subtarget is only minimal upstream) |
| Best port | github.com/dtechterminal/g2425g-openwrt (release v2026.12.1 pre-release; README is now on v2026.12.32, so use the latest) |
| Works | 4× GbE LAN, 2.4+5 GHz Wi-Fi (mt76, off by default), LEDs and buttons, SQM, WireGuard, adblock |
| Experimental | GPON fibre (PPPoE; reported working on Airtel), FXS phone |
| Defaults after install | LAN 192.168.1.254/24, DHCP on, web https://192.168.1.254/, SSH root on port 22, **no password until set** |
| Safety | Installs to slot B (stock in slot A stays as is), one-shot trial boot, returns to stock if not confirmed within 15 min, "Return to stock" button |
| Needs | Root shell on stock firmware (telnet/SSH) → via config backup decrypt/edit/re-encrypt with rajkosto `nokia-router-cfg-tool.py` |
| Warnings | Back up all `mtd` partitions first (`ri`, `bosa`, `romfile` = serial, MAC, PLOAM, optics calibration; do not share). Unplug the fibre before returning to stock. Installer checksums are SHA-256 pinned. |

Sources:
- https://forum.openwrt.org/t/build-for-nokia-g-2425g-a/106936
- https://github.com/dtechterminal/g2425g-openwrt (install guide: notes/install-guide.md)
- https://github.com/dtechterminal/g2425g-openwrt-port/releases/tag/v2026.12.1
- https://github.com/openwrt/openwrt/issues/27277
- Alternatives: bhvym-sudo/openwrt-port-dev-nokia-G-2425G-a-, git2320/nokia-g2425g-openwrt, asifmohd/OpenWrt-EN7528-Builds

## 2. Discovery from the PC (read only) — `phase1_discovery.ps1`

Log: `logs/phase1_discovery_20261211_110338.log`

- The Nokia is connected by LAN cable to PC **Ethernet 4** (Realtek 2.5GbE, ifIndex 5): link up, 1 Gbps.
- Ethernet 4 got **no IPv4 address from DHCP** → PC has `169.254.14.165`. 192.168.1.254 does not reply.
- Nokia replies on IPv6 link-local **`fe80::1%5`**, MAC **`xx:xx:xx:xx:xx:xx`**.
- Web UI "GPON Home Gateway" responds on `http://[fe80::1%5]/` and https (HTTP 200). Pages saved: `logs/login_page_*.html`.
- PC Wi-Fi = 192.168.1.8, gateway 192.168.1.1 (Airtel). **Subnet clash**: the Nokia/OpenWrt default is also 192.168.1.x.
- SSH/telnet port check: done over fe80::1 (banner grab). **Web 80/443 OPEN; SSH 22 and telnet 23 FILTERED/closed.** So stock has no remote shell → must enable via config-backup edit.

### 2b. After factory reset (user reset the box 2026-12-11)
- Nokia now runs DHCP: PC Ethernet 4 got **192.168.1.2**, and the Nokia is at **192.168.1.1** (MAC xx:xx:xx:xx:xx:xx).
- **Subnet clash is now live**: Airtel (Wi-Fi) and Nokia (cable) are both 192.168.1.1/24. Reaching 192.168.1.1 over IPv4 from the PC is ambiguous. Use **`fe80::1%5`** for the Nokia reliably.
- Login page `login.cgi` needs **username + password** (RSA/sjcl-encrypted client-side: jsencrypt.min.js, sjcl.js, crypto_page.js). It is NOT passwordless — a factory reset restores the default/sticker admin account, it does not remove the login.
- Common Nokia/Airtel defaults to try: `admin/admin`, sticker admin password, telecom accounts `AdminGPON`, `ONTUSER`. Need the sticker to be sure.

## 3. Next steps (each only after approval)

1. Sticker details from the user (web user/password, IP, serial). Confirm who owns the box (if it's ISP property that must be returned, flashing is not OK).
2. Read-only port check (22/23) on fe80::1.
3. Stock web login → export config backup → save it here → edit with cfg-tool (enable SSH/telnet + root) → show the diff → import after approval.
4. Root shell → dump all mtd partitions to `backup/` here + SHA-256.
5. Install the latest release `install.sh` (checksum verified) → trial boot → Keep OpenWrt.
6. Root password, SSH key, LAN IP outside 192.168.1.x / 192.168.2.x / 192.168.3.x (suggest 192.168.4.1), Wi-Fi.
