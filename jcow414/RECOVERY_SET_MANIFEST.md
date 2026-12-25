# JCOW414 — Offline recovery set (stock, pre-OpenWrt)

Device: SerComm JCOW414 · MAC xx:xx:xx:xx:xx:xx · Serial <SERIAL-JCOW414> · SSID JioFiber-eA9K9
Captured 2026-12-12 while on stock firmware SRCMTF1_JCOW414_R2.52 (boot_flag=1 → running bank2).

This is the full recovery insurance for this exact unit. KEEP SAFE (unique calibration/MAC).

## Files + checksums

| File | Bytes | MD5 |
|------|-------|-----|
| router_backup.tar.gz (mtd0+mtd1+mtd11+mtd13 + /flash + factory*) | 1,031,029 | d67159d596f5bca4a0aee2cd662ee733 |
| mtd7_tclinux_slave_stock_R2.52.bin (full stock bank2 firmware) | 41,943,040 | dc3d5b0fbabec62ac19e8f67c873403b |

Both verified: local MD5 == router-side MD5.

## Archive contents (extracted/backup/)
- mtd0_bootloader.bin (262144) — bootloader
- mtd1_romfile.bin (262144) — factory calibration, MAC, serial (IRREPLACEABLE)
- mtd11_config.bin (2097152) — config
- mtd13_reservearea.bin (2359296) — dual-image bootflag area
- flash_backup/ — /flash config tree
- factoryMac / factorySerial / factorySSID / factoryWifiPass / factoryHwver / factoryAcsPwd

## MTD layout (from /proc/mtd)
mtd0 bootloader · mtd1 romfile · mtd2 kernel · mtd3 rootfs · **mtd4 tclinux (bank1)** ·
mtd5 kernel_slave · mtd6 rootfs_slave · **mtd7 tclinux_slave (bank2)** · mtd8 opt0 · mtd9 opt1 ·
mtd10 ubifs · mtd11 config · mtd12 ubifs2 · mtd13 reservearea

## Recovery notes
- OpenWrt is flashed to **bank1 (mtd4 tclinux)** only; **bank2 (mtd7) keeps stock R2.52**.
- Software revert: root shell → `/usr/bin/sys bootflag swap` → `reboot` (flag 0↔1). Boot flag 1 = stock bank2.
- Hardware recovery (if bricked): CH341A SPI-NAND programmer + these dumps (romfile is the key).
