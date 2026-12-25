# JODU51642-ODU (Jio AirFiber Outdoor Unit, scrap se liya)

Goal: ODU ko PC se connect karna, login (web / SSH / telnet / ADB / UART) dhoondhna.

## Folder
- `scripts/discover.ps1`: IP/port discovery (Admin PowerShell me chalao)
- `logs/`: sab outputs, photos, UART boot logs yahan

## Device ke baare me (abhi tak pata)
- Jio AirFiber ka outdoor 5G unit. Indoor router (IDU, jaise JIDU6101) ek hi Ethernet cable se isko power + data deta hai (PoE).
- Model JODU51642 ki public info nahi mili. Label/PCB photo se chipset confirm karna hai.

## Step 1: Power (sabse zaroori)
- Label par input voltage dekho (jaise "48V ⎓ x A", "PoE", "802.3at").
- Usi hisaab se PoE injector lagao. 48V 802.3af/at injector (Gigabit) common hai.
- Galat voltage = device dead. Passive 24V ya 12V direct mat lagao jab tak label na kahe.

## Step 2: Network
1. Injector: "PoE OUT" -> ODU, "LAN/DATA IN" -> PC.
2. LED/boot ke 1-2 min wait.
3. Admin PowerShell:
   `powershell -ExecutionPolicy Bypass -File G:\research\newWork\JODU51642-ODU\scripts\discover.ps1 -Adapter "Ethernet"`
4. Wireshark bhi chala ke dekho: ODU jo bhi DHCP/ARP/LLDP packet bhejta hai usme uska IP/MAC dikhega.
   Capture `logs/` me save karo.

## Step 3: Agar network pe kuch na mile
- Case kholo, PCB par UART (3-4 pin: GND, TX, RX, VCC) dhoondho.
- USB-TTL adapter (3.3V!) se 115200 baud par boot log lo, `logs/uart-boot.txt` me save.
- USB port/test-pads ho to ADB/Qualcomm diag check karo.

## Notes / Findings
(yahan update karte jayenge)

- 2026-12-16: User ne setup ki photo bheji. Usme Jio ka white cube = IDU (WiFi router). Chhota white Jio box = PoE adapter.
  Adapter se ek cable upar roof par ODU ko jaati hai (power + data), dusri IDU ko. UPS par diagram bhi "Roof unit" aur "Base unit" dikhata hai.
  => ODU ko chalane ke liye yahi Jio PoE adapter (ya same voltage/pinout wala injector) chahiye. PC ko adapter ke IDU/LAN port par lagao.
  TODO: adapter ka label (Output V/A) aur ODU ka label photo karna.

- 2026-12-16: PoE injector label mil gaya (photo: logs/photos/poe-injector-JPI-435AW-label.jpg)
  - Model JPI-435AW, Wisepower Enterprise India, **Passive PoE Injector**
  - Input 90-270VAC 50/60Hz 1.5A
  - DC Output (barrel jack) 12V 2.9A 35W max -> IDU (cube router) ka power
  - **PoE DC Output 54V 0.56A 30W max -> ODU**
  - PoE pinout: **+ on pins 1,2,4,5 / − on pins 3,6,7,8** (non-standard, normal 802.3af/at injector se match nahi hota)
  - Link speed 10M/100M/1000M/2500Mbps (ODU shayad 2.5G link deta hai)
  - **WARNING: PoE output wala RJ45 kabhi PC/laptop/switch me mat lagana, 54V passive se NIC jal jayega.**
  - PC connection: injector ka DATA RJ45 lead (jo 12V barrel ke saath IDU ko jaata hai) -> PC. 12V barrel khula chhod do.

- 2026-12-16: ODU ki photo (logs/photos/odu-ports-label.jpg)
  - Ports: RJ45 (threaded waterproof gland ke andar) = PoE IN + data
  - **USB-C port** "PRESS" rubber flap ke neeche, uske paas chhota pinhole (shayad reset)
  - LEDs: Power, 5G
  - White octagon cap = breather vent (button nahi)
  - Label: MAC D8:7C:..., RSN RSVODAKA..., **EID 89033...** => andar eSIM hai
  - Next: USB-C ko PC se lagake `scripts/usb-check.ps1` chalao (ADB / RNDIS / Qualcomm diag / COM dekhna)

- 2026-12-16 18:42: ODU ko extender 2 (JIDU6J11 OpenWrt, LAN 192.168.3.1) ke WAN port se joda, JPI-435AW injector ke through.
  Read-only SSH check (log: logs/odu_via_ext2_*.log):
  - WAN link UP: pehle 10M/Half, phir **1Gbps/Full** (ODU boot ho raha tha)
  - WAN par udhcpc DHCP discover bhej raha hai, **ODU ne abhi tak IPv4 DHCP reply nahi diya**
  - WAN neighbour: **fe80::da78:c9ff:fee6:cdbb, MAC xx:xx:xx:xx:xx:xx** = ODU (label MAC se match). ODU IPv6 link-local par zinda hai.
  - Next: ODU poora boot hone do (2-5 min), phir dobara WAN status dekho; ODU ki services pehchaan'ni hain.

- 2026-12-16 18:43: ODU ki dono LED green (Power + 5G). Log: logs/wan_check_*.log
  - wan6 UP, public IPv6 2409:40c4:... mila (2409:40xx = Jio range). IPv4 DHCP abhi bhi reply nahi.
  - ODU 5G par register ho gaya hai; iska matlab eSIM abhi active hai.

- 2026-12-16 19:xx: ODU ke management interface tak pahunchne ki koshish (extender se, read-only; logs odu_web*.log)
  - ODU sirf IPv6 link-local (fe80::da78:...) aur routed GUA deta hai, koi IPv4/DHCP server nahi.
  - Extender se ODU ki http/https khulti nahi (uclient-fetch: "Operation not permitted"); ODU koi normal web-admin expose nahi kar raha.
  - NATURE: AirFiber ODU ka customer-facing login NAHI hota. Use operator (Jio) manage karta hai (TR-069/remote), aur wo sirf official IDU (JJDU/cube router) se pair hota hai jo use authenticate karta hai.
  - Iska matlab: PC/extender se seedha "ODU me login" wala admin page milne ki ummeed kam. ODU ko sirf Jio ka apna IDU hi poora chala/manage kar sakta hai.
  - Hardware access ka asli rasta: USB-C debug port (usb-check.ps1) ya PCB UART. Internet/data use is scrap unit par kisi aur ke Jio account ka hai, wo use nahi karna.

- 2026-12-16 19:xx: ODU reachability pakka test (logs odu_ports*.log)
  - ODU link-local fe80::da78:c9ff:fee6:cdbb **PING karta hai (4ms)** -> L2/L3 zinda.
  - MAC-derived GUA ping nahi, aur **saare TCP ports CLOSED**: 22,23,80,443,8080,8443,7547(TR069),161(snmp),1900,5000,8000.
  - CONCLUSION (confirm): ODU koi network login/admin/SSH/web expose NAHI karta. Ye data-plane modem hai jo sirf IDU ke saath provisioning protocol bolta hai. Network se "login" possible nahi.
  - Bacha rasta sirf: USB-C debug / UART (baad me).
