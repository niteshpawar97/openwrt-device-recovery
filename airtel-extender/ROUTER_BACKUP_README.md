# Router config backups – JioRouter AX6000 (JIDU6J01), OpenWrt 25.12.6

| File | What it is |
|---|---|
| `backup_pre_airtel.tar.gz` | State **before** any repair (old relay setup, broken with Airtel) |
| `backup_final_20261210_172951.tar.gz` | **Final working state**: 2.4 GHz uplink to <UPLINK_SSID>, routed NAT, LAN 192.168.2.1 + DHCP, SSIDs <LOCAL_SSID>_2G/<LOCAL_SSID>_5G, adblock (SafeSearch ON), watchdog cron, IST timezone, SSH key. md5 36a0e08b80737d098bc421faf3cce0ce |

## How to restore
LuCI `http://192.168.2.1` → System → Backup / Flash Firmware → **Restore backup** → choose the .tar.gz → Upload. The router reboots with that config.

Note: the archive holds Wi-Fi passwords and the router's config. Keep it private.
