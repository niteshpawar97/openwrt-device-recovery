# Phase 4 — OpenWrt installed ✅ (2026-12-11)

## Result
OpenWrt is permanently installed on the Nokia G-2425G-A and running.
- **OpenWrt SNAPSHOT r0-76fa539**, target `econet/en7528`, arch `mipsel_24kc`, kernel **6.18.66**.
- Installed to **slot B** (mtd4 "image1") from stock, via dtechterminal `install.sh` v2026.12.32 (`--bundle` offline).
- Slot-B write **read-back verified** (sha256 8a9cce1a...).
- `g2425g-bootflag commit-slot1 --write` done → **commit=1, active=1** = "Keep OpenWrt" permanent. No 15-min revert.
- **SSH works**: `root` / `TempOwrt#2026` at `192.168.1.254:22` (dropbear). Also HTTPS LuCI at https://192.168.1.254/.
- LAN changed to **192.168.4.1/24** (2026-12-11) to avoid Airtel 192.168.1.x clash; DHCP serves 192.168.4.x (PC got 192.168.4.117).

## Access (new IP 192.168.4.1)
- SSH: `ssh root@192.168.4.1` (password `TempOwrt#2026`) — over cable on Ethernet 4. (Fresh OpenWrt used SSH 'none' auth before the password; scripts/owrt.py handles both.)
- Web (LuCI): http://192.168.4.1/ or https://192.168.4.1/ (self-signed). Setup wizard at /cgi-bin/luci/admin/setup (user chose setup/test role for now).
- PC Ethernet 4 renewed to 192.168.4.117. If it ever shows 169.254/old IP: `ipconfig /release "Ethernet 4"; ipconfig /renew "Ethernet 4"`.

## Backups / recovery (all in backup/)
- `config.ORIGINAL.cfg` — stock config (admin/admin).
- `mtd/` — all 15 partitions, sha256 verified both sides (incl. ri/bosa/romfile/flag).
- `flag_recovery/flag.blk0.bin` — ORIGINAL stock boot-flag (pre-install), verified. Restore to go back to stock boot.
- `flag_recovery/commit_flag.blk0.bin` — post-commit flag state.

## Revert to stock (if ever needed)
- Easiest: OpenWrt LuCI → System > Firmware → "Return to stock", or `g2425g-bootflag commit-slot0 --write` then reboot (stock untouched in slot A).
- Or restore `flag_recovery/flag.blk0.bin` with `g2425g-bootflag restore`.
- Stock after factory default: 192.168.1.254, AdminGPON / ALC#FGU.

## What works on this port (per dtechterminal)
4× GbE LAN, 2.4/5 GHz Wi-Fi (WPA3, OFF by default), LEDs/buttons, SQM, WireGuard, adblock, HW NAT. GPON fibre experimental (not used here).

## Follow-ups (ask user)
1. Change root password from the temporary one.
2. LAN IP clashes with Airtel (both 192.168.1.x). If using alongside Airtel as AP/extender, change OpenWrt LAN (e.g. 192.168.4.1) — consistent with the other extenders (192.168.2.1 / .3.1).
3. Enable Wi-Fi + set SSID/password.
4. Decide role: standalone router vs AP/extender off Airtel.
5. SSH key auth instead of password (known_hosts/keys kept in newWork like the other routers).
