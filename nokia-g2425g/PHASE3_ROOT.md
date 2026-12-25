# Phase 3 — Root shell on stock G-2425G-A (firmware 3FE49362JJIJ50)

## Device facts (from decrypted config)
- Model `G-2425G-A`, Manufacturer `ALCL`, OUI `4C0617`
- Serial `<SERIAL-NOKIA>`, HW `3FE48299DEAB`, **SW `3FE49362JJIJ50`**
- Airtel-branded HGU. Not connected to fibre (standalone) → OLT-blacklist risk N/A.

## What we learned
- SSH enabled (dropbear 2017.75) via Access Control LAN=Allow. `admin`/`admin` logs into a **restricted "User CLI (Zebra 0.95)"**, not root.
- `enable` → `shell` asks **Password2** (unknown); command injection `; /bin/sh; #` also rejected → **patched on this firmware**.
- Working root method for this firmware = **config edit** (India Broadband Forum, thread 220038, OP tagged 3FE49362JJIJ50):
  - `TelnetSshAccount`: Enable `True`, UserName `ONTUSER`, Password `admin`
  - `LimitAccount_ONTUSER`: `true` → **`false`** (drops ONTUSER into busybox instead of vtysh)
  - Then telnet/ssh as `ONTUSER` / `admin` → busybox root.
- **Do NOT** run `ritool set OperatorID`, change OperatorID to 0000, or set onumode and hard-reset → those brick / lock out (UART-only recovery). We only need root to run the OpenWrt installer, so we skip all operator/ONU steps.

## Prepared (router not yet changed by this)
- `backup/config.root.xml` — config.modified.xml + 3 edits (SSH switch true already; TelnetSshAccount; LimitAccount_ONTUSER false).
- `backup/config_ROOT.cfg` (sha256 `4f39818e...`), repacked `-ple<G2425pass> ... 0xffffffff`, **roundtrip verified**.
- Password note: using plaintext `admin`. If ONTUSER login fails after import, retry with ealgo="ab" encrypted password (cfgtool `-e admin` → `OYdLWUVDdKQTPaCIeTqniA==`, add `ealgo="ab"` attr).

## ✅ ROOT ACHIEVED (2026-12-11)
Imported config_ROOT.cfg, re-applied ACL (SSH+Telnet LAN=Allow). Login `ONTUSER` / `admin` over SSH → **uid=0(root)** busybox.
- Kernel: Linux 3.18.21 SMP mips (buildroot 2015.08.1), hostname AONT.
- Reliable SSH path: `fe80::1%5` (IPv4 192.168.1.1 is ambiguous — equal-metric routes via Ethernet 4 AND Wi-Fi/Airtel). scripts use a hand-built IPv6 scoped socket (paramiko sock=).
- /proc/mtd (15 parts): mtd0 bootloader(256K), mtd1 romfile(256K), mtd2 linux(34M), mtd3 rootfs(~30M), mtd4 image1(34M), mtd5 image_oflt(15M), mtd6 config(8M), mtd7 log(12M), mtd8 extfs(6M), mtd9 bosa(256K), mtd10 flag(256K), mtd11 flagback(256K), mtd12 ri(256K), mtd13 riback(256K), mtd14 data(110M).
- Device tools: dd, sha256sum, md5sum, cat present. RAM ~226M (only ~28M free) → stream dumps, no device staging.

## NEXT (needs approval — changes router)
1. Web UI → Maintenance > Backup and Restore → Import `backup/config_ROOT.cfg`. Wait for reboot.
2. Web UI → Security > Access Control: set **SSH LAN = Allow** and **Telnet LAN = Allow**, Save (import may reset ACL to Deny, same as last time).
3. Login `ONTUSER` / `admin` (SSH or telnet) → expect busybox root. Confirm `id` = uid 0.
4. Then Phase 4: dump all mtd → `backup/mtd/` + sha256, then run dtechterminal OpenWrt installer.

## Rollback
Re-import `backup/config.ORIGINAL.cfg`, or Maintenance > Factory Default (then AdminGPON / ALC#FGU at 192.168.1.254).
