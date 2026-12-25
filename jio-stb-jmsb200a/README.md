# Jio Set-Top Box (JMSB200A) — ADB Unlock, Sideload & Debloat

Yeh guide Jio STB **JMSB200A** ko unlock karke usme network ADB enable karna, custom
launcher + apps sideload karna, aur Jio ke ads/telemetry/auto-update ko hatana (debloat)
cover karta hai. Sab kuch Windows PC se, ghar ke Wi-Fi par.

> ⚠️ **Apne hi box par karo.** Factory reset se box wapas default par aa jaata hai agar
> kuch galat ho. Yeh educational / personal-device recovery ke liye hai.

---

## Zaroori baat: 32-bit box hai

JMSB200A ka CPU **32-bit `armeabi-v7a`** hai (64-bit `arm64` nahi). Jab bhi koi app ka
APK download karo, hamesha **armeabi-v7a (arm / armv7)** wala variant lo, warna app
"not installed" ya crash karega. (APKMirror par har app ke multiple arch builds hote hain.)

---

## Kya-kya chahiye (Prerequisites)

Windows PC par install karo:

| Tool | Kaam | Link |
| :--- | :--- | :--- |
| **ADB (platform-tools)** | Box se connect karne ke liye | https://developer.android.com/tools/releases/platform-tools |
| **Git for Windows** | Bash terminal | https://gitforwindows.org/ |
| **Python 3** | Unlock scripts | https://www.python.org/downloads/ (Add to PATH ✔) |
| **Docker Desktop** | Local DNS/ACS backend (unlock ke liye) | https://docs.docker.com/desktop/ |
| **Technitium DNS** | Local DNS override | https://technitium.com/dns/ |

---

## Step 1 — Box unlock + network ADB enable

Yeh kaam ek maintained open-source tool se hota hai (iska apna repo + license hai, isliye
yahan copy nahi kiya — direct clone karo):

```bash
git clone https://github.com/ilikechocopies/sideload-jiostb.git
cd sideload-jiostb
# README ke steps follow karo: Docker + Technitium DNS + proxy listener, phir:
./stage1.sh
```

Yeh tool karta hai:
- 🔓 **Network ADB enable** (2037 tak valid)
- 🚀 **Monet Launcher** install (stock cluttered launcher replace)
- ⚡ **Shevery** (Shizuku-compatible) — privileged permissions, taaki reboot ke baad bhi
  ADB wapas on kar sako
- 🛑 **Auto-update / TR-069 / telemetry remove**: `com.jio.httpupdate`,
  `com.jio.usbupdate`, `com.jio.tr069client`, `com.rjil.jio.stb.commandreceiver`,
  `com.jio.backgroundscheduler`
- 🚫 **Boot ads remove**: `com.jio.stbadservice`

> Supported: JMSB200A / JMSC200Av2 across firmware `22.1.09`, `24.1.39`, `25.1.9` aur older.

---

## Step 2 — ADB se connect

```bash
adb connect <STB-IP>:5555
adb devices          # device "device" dikhna chahiye (unauthorized/offline nahi)
```

STB ka IP router ke DHCP client list me ya box ke Settings → Network me milega.

---

## Step 3 — Apps install (sideload)

Jio ne box par APK ko TV se click karke install karna disable kar rakha hai — **har app
ADB se hi install hogi**:

```bash
adb install "vlc-armeabi-v7a.apk"
adb install "kodi-armeabi-v7a.apk"
adb install "smarttube.apk"
adb install "tvbro.apk"     # browser
```

APKs khud download karo (32-bit build!):
- **SmartTube** — https://github.com/yuliskov/SmartTube/releases
- **Kodi** — https://kodi.tv/download/ (Android → armeabi-v7a)
- **VLC** — https://www.videolan.org/vlc/download-android.html (armeabi-v7a)
- **TV Bro** — https://github.com/truefedex/tv-bro/releases

> APK files is repo me include nahi hain (size + copyright). Upar ke official sources se lo.

---

## Step 4 — Debloat verify

```bash
adb shell pm list packages | grep -iE 'jio|ad|update|tr069'
```

Jo packages Step 1 me hata diye wo list me nahi dikhne chahiye. Agar koi ROM-protected
hai to wo "disabled" hoga (uninstalled nahi) — wo bhi theek hai.

---

## Agar kuch toot jaaye

- Box ka **Factory Reset** karo (Settings → Device → Reset) → default par aa jaayega → phir
  se Step 1.
- Wi-Fi issue: network **Forget** karke dobara connect.

---

## Credits

Unlock tooling: [ilikechocopies/sideload-jiostb](https://github.com/ilikechocopies/sideload-jiostb)
(aur fork [rvnvamshikrishna/sideload-jiostb](https://github.com/rvnvamshikrishna/sideload-jiostb)).
Un repos ki apni license + instructions follow karo.
