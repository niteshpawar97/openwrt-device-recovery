# JCOW414 → Wi-Fi Extender (OpenWrt) — Findings

**Goal:** Turn a SerComm JCOW414 (JioFiber router) into a Wi-Fi extender that uplinks
**wirelessly** to the Airtel AirFiber network (no ethernet cable possible to this unit).
Same pattern as the earlier OpenWrt extenders, on new hardware.

**Decisions (user, 2026-12-12):** wireless uplink (no cable), flash OpenWrt.

---

## 1. Hardware

| Part | Detail |
|------|--------|
| Model | SerComm **JCOW414** (Reliance JioFiber Home Gateway) |
| SoC | **EcoNet EN7528HU**, dual-core MIPS 1004Kc little-endian |
| RAM | ~432 MB usable on OpenWrt |
| Flash | SPI-NAND, **dual-bank** |
| Wi-Fi 2.4 GHz | MediaTek **MT7603E** |
| Wi-Fi 5 GHz | MediaTek **MT7613E / MT7663** |
| LAN | 4× Gigabit (DSA, bridged `br-lan`) |
| USB | USB 2.0 + USB 3.0 host |
| Stock admin | `http://192.168.29.1` — login `admin` / (custom password, confirmed working) |
| Back label | SSID `JioFiber-eA9K9` |
| **Current firmware** | **`SRCMTF1_JCOW414_R2.52`** (LOCKED → downgrade to R2.15 required) |
| Serial | <SERIAL-JCOW414> |

**Device state confirmed 2026-12-12:** admin UI reachable at 192.168.29.1, login works.
On R2.52, so the R2.15 downgrade step is mandatory to get root.

## 2. OpenWrt support status

- Official ToH page exists: https://openwrt.org/toh/sercomm/jcow414
- EN7528 has its own **`econet` MIPS target** in OpenWrt (not the ARM en7523 target).
- **Works on OpenWrt:** both Wi-Fi radios (factory NVMEM cal), all 4 LAN, USB (storage +
  tethering), LuCI. → Everything an extender needs.
- **Does NOT work:** GPON / fiber WAN (optical driver not upstream; dexapro fork stuck at O3).
  **Irrelevant to us** — uplink is Wi-Fi, not fiber.

## 3. Candidate firmware images

| Repo | Image | Notes |
|------|-------|-------|
| **Asjohn720** (wiki-referenced) | `openwrt-jiofiber_jcow414_v1.1.trx` (~13.8 MB) | SHA-256 `43112eacecdcea64bb213520df50df18cbcd68fc4682932807e915e97883feb2`. "HW verified" badge. |
| dexapro-on-lexapro (fork) | `openwrt-econet-en7528-jiofiber_jcow414-squashfs-tclinux.trx` | kernel 6.18, adds USB tethering + RGB status LEDs (red/green/blue on GPIO 27/25/23). GPON stuck O3. |

- Asjohn v1.0 (fallback): SHA-256 `0b0f45956c85d046bf2c77257f9d39bf936f54e20a5accaba752f64563a39c6d`.
- dexapro's RGB LED support matches the watchdog LED pattern used on the earlier extenders.

## 4. Flashing procedure (both repos agree)

1. **Downgrade to R2.15** (required — R2.41/R2.52 lock root with random passwords).
   Files `SRCMTF1_JCOW414_R2.15.img` + `.sig` (gpsarathy raw, or Jio OTA mirror
   `http://fota.slv.fxd.jiophone.net/ONT/Sercomm/JCOW414/`).
   Admin UI → Maintenance → Firmware Upgrade → select both → Proceed (~2–3 min).
2. Maintenance → Backup/Restore → **Backup** → get `RSV..._JCOW414.enc`.
3. **Patch backup** with the repo's unlocker tool → `backup_root_ready.enc`.
   (OpenSSL passphrase per Asjohn: `BE F2 26 75 7C B1 49 CB 04 CD CA 84 DC 5B E9 55`.)
4. Maintenance → Backup/Restore → **Restore** `backup_root_ready.enc`.
   UI says "checksum error" — **expected**, payload already ran as root.
5. `telnet 192.168.29.1 23` → user `root`, pass `password`.
6. On PC (in TRX folder): `python -m http.server 8000`.
7. On router: `cd /tmp && wget http://<PC_IP>:8000/<image>.trx -O openwrt.trx`.
8. Flash: `mtd -f write /tmp/openwrt.trx tclinux`  (`-f` bypasses stock TRX header check).
9. `/usr/bin/sys bootflag swap` then `reboot`.
10. Connect to LAN1, browse `http://192.168.1.1` (LuCI).

Bank layout: **bank1 `tclinux` (mtd4) = OpenWrt**, **bank2 `tclinux_slave` (mtd7) = stock R2.15 recovery**.

## 5. ⚠️ Real risks / open questions (verify before flashing)

- **Recovery is weaker than the guides imply — see RECOVERY.md.** Bootloader is LOCKED
  (no known creds, no U-Boot fallback), no TFTP recovery, and the "auto-rollback to stock bank"
  claim is UNCONFIRMED. If a bad flash stops the device booting far enough to SSH in and run
  `bootflag swap`, the only recovery is a **CH341A SPI-NAND hardware programmer** (case open).
- UART J4 known (3.3V, 115200 8N1) but a locked bootloader means serial alone won't unbrick.
- Mitigation: OpenWrt is written only to bank1; bank2 keeps stock R2.15. Many community users
  succeeded. Tail risk = hard brick needing a programmer. **User must accept this before flash.**
- Both are single-author community projects, self-reported testing.

## 5b. PIVOT (2026-12-12): no-downgrade path — R2.52 blocks the downgrade

Attempting the R2.15 downgrade on R2.52 failed in the web UI with **"Firmware file is
invalid or corrupted"** — R2.52 anti-rollback/signature validation rejects the older image
(our R2.15 files are verified good; it's the device refusing it). The downgrade-bypass loop
(`firmCheckRes.txt`) needs root first → chicken-and-egg.

**New plan = deepak9655 "no-downgrade" toolkit** (scripts read + vetted, clean):
`downloads/no-downgrade-scripts/`. Pre-auth root via **JFxploit F-01** — unauth command
injection in `meshApi.cgi` through the `RequestMethod` header (starts telnetd:23, opens
fwInBypass, sets root pw `password`). Works directly on R2.52, no downgrade.

Steps (run from PC, which reaches 192.168.29.1):
1. `exploit_root.py` → root telnet (reversible: reboot clears it).
2. `backup_partitions.py` → dumps mtd0 bootloader, **mtd1 romfile (MAC+calibration, unique)**,
   mtd11 config, mtd13 reservearea, /flash, /tmp/factory* → PC, MD5-verified. ← RECOVERY INSURANCE.
3. `upload_firmware.py <trx>` → streams TRX to /tmp/fw.trx (TCP, MD5-verified).
4. `flash_and_swap.py` → `mtd -f write /tmp/fw.trx tclinux` (bank1) → `sys bootflag swap` →
   verify `boot_flag = 0` → reboot. Bank2 stock stays intact.

Image to flash: **Asjohn720 `openwrt-jiofiber_jcow414_v1.1.trx`** (verified, most vouched).
Scripts are image-agnostic (path arg). Bank swap: `/usr/bin/sys bootflag swap`
(deepak9655 also mentions `/usr/sbin/en75_chboot swap` as alt).

Prereqs confirmed: Python 3.14, router up, port 80 open, port 23 closed (exploit opens it).

## 5c. FLASH SUCCESS (2026-12-12)

Flashed via no-downgrade path. `mtd -f write /tmp/fw.trx tclinux` OK → `sys bootflag swap`
→ boot_flag 1→0 → reboot. Device booted into **OpenWrt-Asjohn720 1.1 JCOW414**
(board `jiofiber,jcow414`), SSH+LuCI up, root no-password, **phy0+phy1 both present**.
Stock R2.52 preserved in bank2 (mtd7). Revert = `sys bootflag swap` back to flag 1.

Recovery set saved + verified in `router_backup_full/` (see RECOVERY_SET_MANIFEST.md):
router_backup.tar.gz (md5 d67159d5…) + mtd7 full stock (md5 dc3d5b0f…).

**Subnet collision found:** OpenWrt default LAN 192.168.1.1 collides with the home/Airtel
Wi-Fi (also 192.168.1.0/24, gw 192.168.1.1). PC ethernet = 192.168.1.117 (OpenWrt DHCP),
PC Wi-Fi = 192.168.1.8 (home). Reach OpenWrt by binding to the ethernet source IP, OR
(fix) move OpenWrt LAN to 192.168.4.1 (next in the 192.168.2.1/.3.1 extender series).

## 6. Remaining work (extender config)
- Move LAN to 192.168.4.1 (fix collision), set root pw, install SSH key, seed known_hosts.
- Wireless uplink (station) to the main network + AP SSIDs (dual band) + relayd/routed NAT.
- Match prior extenders: adblock+SafeSearch, watchdog w/ status LED (dexapro build has RGB LEDs;
  this is the Asjohn720 build — check LED support), IST timezone.
- NEED FROM USER: which network to extend (SSID+pass), placement, uplink band, desired SSIDs/subnet.

## 6-old. Next step (gating)

Get the device's current state: connect to it, confirm admin access, read the **firmware
version** from the admin UI. Nothing gets flashed before that + a full stock backup is saved here.

## 7. Sources
- https://openwrt.org/toh/sercomm/jcow414
- https://github.com/Asjohn720/jiofiber-jcow414-openwrt
- https://github.com/dexapro-on-lexapro/jio-jcow414-openwrt
- https://github.com/zke-7D6/jio-jcow414-research (UART / hardware)
- https://github.com/SwastikGorai/..., https://github.com/UdayKhare09/jcow414-openwrt (forks)
