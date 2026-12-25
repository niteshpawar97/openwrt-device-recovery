# JCOW414 — Recovery / Unbrick reference (READ BEFORE FLASHING)

Source: zke-7D6/jio-jcow414-research (UART, multimeter-confirmed) + arnab8820/jcow414-stock-rom
(bank2 dump + boot log). Saved 2026-12-12.

## ⚠️ Honest risk summary

The dual-bank design is NOT a guaranteed software safety net:

- **Bootloader is LOCKED.** EcoNet loader (v1.1, "EN7528 ... free bootbase"). Both boot-interrupt
  prompts (`Press 'x'/'b'...` and `Press any key ... boot command mode`) drop to a
  `Username:/Password:` prompt with **no known credentials**. No U-Boot fallback.
- **No TFTP recovery** (port 69 closed). No documented xmodem recovery.
- **Auto-rollback is UNCONFIRMED.** The "boots stock bank if OpenWrt fails CRC" claim in the
  flashing guides is not verified by any boot log. `boot flag = 0` just names the active bank.
- A real-world bad flash (arnab8820 boot log) shows OpenWrt looping on
  `Kernel panic - not syncing: no dtb found` — i.e. a stuck device.

**Therefore:** if the OpenWrt flash leaves the device unable to boot far enough to SSH in and
swap banks back, AND the bootloader does not auto-rollback, the ONLY recovery is **hardware**:
a CH341A SPI-NAND programmer to reflash the NAND chip externally (case open, chip clip/desolder).

## What keeps risk manageable

- We write OpenWrt **only to bank1 (`tclinux`, mtd4)**. Bank2 (`tclinux_slave`, mtd7) keeps
  stock R2.15 untouched.
- Recovery plan A (software): from OpenWrt or telnet, `/usr/bin/sys bootflag swap` + reboot to
  return to the stock bank. Works IF the device boots far enough to run it.
- Many community users flashed this successfully (multiple repos, "HW verified"). Practical
  success looks common; the tail risk is a hard brick needing a programmer.

## Hardware recovery assets (if it bricks)

- CH341A USB SPI programmer + SOP8/clip (NAND is MT29F2G01, mfr 0x2c dev 0x24, 256MB /0x10000000).
- Stock bank2 image for reflash: `jcow414_stock_bank2_tclinux_slave.bin` (41 MB) from
  arnab8820/jcow414-stock-rom (also reservearea.bin, boot-log.txt).

## UART serial console (for diagnosis — won't unbrick a locked bootloader by itself)

- Header **J4** (4 pins, populated, PCB front, between the 2200µF cap and the RF shield).
- Pin 1 = GND, Pin 2 = TX (router→adapter RX), Pin 3 = RX (adapter TX→router), Pin 4 = VCC 3.3V
  (leave floating).
- 3.3V logic (e.g. CP2102). **115200 8N1**, no flow control.
- TTY is shared with daemons, so the login line gets noisy daemon output mixed in.

## Flash partition facts (from boot log; treat offsets as unconfirmed)

- DRAM 512MB. SPI-NAND MT29F2G01, 256MB.
- `tclinux` primary @ ~0x80000 ; `tclinux_slave` backup @ ~0x2880000 (README inference, unverified).
