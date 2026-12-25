# Spare router: how to swap it in (Hindi/Hinglish)

**Spare:** JioRouter AX6000 **JIDU6J11** (Qualcomm), hostname `OpenWrt-spare`
**Main:** JioRouter AX6000 JIDU6J01 (MediaTek), ground floor

## Extender 1 kharab ho jaaye to (2 minute)
1. Extender 1 ka power aur cables nikalo.
2. Spare (JIDU6J11) ko **usi jagah** rakho.
3. Set-top box ki LAN cable spare ke **LAN1** port mein lagao.
4. Power on karo. **3 minute** ruko. Spare apne aap Airtel (`<UPLINK_SSID>`, 2.4 GHz) se judega.
5. Phone, TV aur Alexa mein Wi-Fi **`<LOCAL_SSID>_2G`** ya **`<LOCAL_SSID>_5G`** chuno. **Password wahi hai** jo <LOCAL_SSID> ka hai.
6. Ho gaya. Set-top box cable par hai, to wo apne aap chalega.

## Spare ki settings (2026-12-10)
| | Value |
|---|---|
| Wi-Fi | <LOCAL_SSID>_2G (2.4 GHz ch 8, 40 MHz) / <LOCAL_SSID>_5G (5 GHz ch 36, 80 MHz), WPA2, <LOCAL_SSID> password |
| Airtel uplink | Wi-Fi client → `<UPLINK_SSID>` (2.4 GHz), DHCP. The **WAN port** also works if an Airtel LAN cable is plugged in |
| LAN / panel | **http://192.168.3.1** (LuCI), DHCP 192.168.3.100–249 |
| Adblock | AdGuard + AdGuard tracking + certpl (~334k domains), **SafeSearch ON** |
| Watchdog | `/usr/bin/wwan-watchdog.sh` every 2 min (cron). Recovers the uplink and syncs the clock |
| Timezone | IST |
| SSH | PC key installed. Host key in `extender2/known_hosts` |

## Dhyan rakhein
- **Airtel ka Wi-Fi password badlein to dono routers mein update karna hoga.** Warna swap ke baad spare judega nahi.
- Spare ko bahut din (mahino) band rakhne ke baad lagao to pehli baar 3–5 minute lag sakte hain. Watchdog aur NTP khud sambhal lenge.
- Firmware **OpenWrt SNAPSHOT** hai. Isko upgrade (sysupgrade) **mat** karna, jab tak koi check na kare.
- Spare ko on rakh kar store karne ki zaroorat nahi. Band karke rakho. Extender 1 ke saath on rahe to bhi takraav nahi hoga (naam aur IP alag hain), lekin dono same channel par honge, to thoda interference hoga.

## Restore
- Config backup: `router_backup/spare_20261210_201309.tar.gz` (md5 526c3aff…)
- LuCI → System → Backup / Flash Firmware → Restore backup.
- Router par purani settings: `/etc/config/backup_pre_spare/`, `/etc/config/backup_pre_safety/`
