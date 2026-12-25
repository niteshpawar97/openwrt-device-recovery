# OpenWrt / Router / STB Recovery & Setup

Mere kuch home-networking projects ke **guides + scripts** ek jagah. Har folder ek device
hai: usko diagnose karna, root/unlock karna, OpenWrt flash karna, ya debloat karna — step
by step, jaisa maine kiya.

> ⚠️ **Sirf apne hi devices par karo.** Firmware flashing se device brick ho sakta hai.
> Yeh notes educational / personal-recovery ke liye hain. Pehle pura guide padho.

---

## Projects

| Folder | Device | Kya hota hai |
| :--- | :--- | :--- |
| [`airtel-extender/`](airtel-extender/) | OpenWrt router as Airtel Wi-Fi extender | Diagnose → repair → SQM/adblock/watchdog/Tailscale |
| [`nokia-g2425g/`](nokia-g2425g/) | Nokia G-2425G-A ONT | SSH enable → root → OpenWrt flash (EN7528) |
| [`jcow414/`](jcow414/) | JioFiber JCOW414 (EN7528 MIPS) | Root unlock → OpenWrt → wireless extender |
| [`jio-stb-jmsb200a/`](jio-stb-jmsb200a/) | Jio Set-Top Box JMSB200A | ADB unlock → sideload apps → debloat (32-bit!) |
| [`jodu51642-odu/`](jodu51642-odu/) | Jio AirFiber outdoor unit (ODU) | Scrap unit se PC login / discovery |

Har folder me uska apna `README` ya `PHASE*.md` padho — wahi main guide hai.

---

## Dost ke laptop par setup (quick start)

1. **Clone:**
   ```bash
   git clone <is-repo-ka-url>
   cd openwrt-device-recovery
   ```

2. **Tools install karo** (jo project kar rahe ho uske hisaab se):
   - **SSH / SCP** — OpenWrt/router projects ke liye (Git for Windows ya Windows OpenSSH)
   - **Python 3** — `nokia-g2425g/scripts/` wale helpers ke liye (`pip install paramiko`)
   - **ADB platform-tools** — Jio STB ke liye
   - PowerShell scripts Windows par, `.sh` scripts Git Bash / OpenWrt box par chalte hain

3. **Credentials set karo** — kahin hardcoded secret nahi hai. Jahan zaroorat ho:
   ```bash
   cp nokia-g2425g/scripts/creds.env.example nokia-g2425g/scripts/creds.env
   # phir creds.env me apne device ka IP / user / pass daalo
   ```
   `creds.env` `.gitignore` me hai — commit nahi hoga.

4. Apne device ka folder kholo aur uska guide follow karo.

---

## Important notes

- **Firmware binaries / APKs is repo me NAHI hain** (size + copyright). Har guide me
  official download links diye hain — wahan se khud lo.
- **Device-specific backups (mtd dumps, config XML, serials, MAC) include nahi hain** —
  wo har device ke unique hote hain aur secrets rakhte hain. Apne device ka apna backup
  flashing se pehle khud lena (guides me kaise bataya hai).
- Scripts me jahan `<PLACEHOLDER>`, `x.x.x.x`, ya `admin/admin` jaisa dikhe — apna actual
  IP / password daalna.

---

*Yeh G Research ka personal recovery notes archive hai. Use at your own risk.*
