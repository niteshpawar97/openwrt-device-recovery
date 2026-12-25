<div align="center">

# 📡 OpenWrt / Router / STB Recovery & Setup

**A hands-on collection of guides and scripts for rooting, flashing, and reviving home-networking gear.**

Nokia ONTs · JioFiber routers · Jio Set-Top Boxes · Jio AirFiber ODU · OpenWrt Wi-Fi extenders

<br>

![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20Linux%20%7C%20OpenWrt-blue)
![Shell](https://img.shields.io/badge/scripts-Bash%20%7C%20PowerShell%20%7C%20Python-green)
![Firmware](https://img.shields.io/badge/firmware-OpenWrt-orange)
![License](https://img.shields.io/badge/use-educational%20%2F%20personal-lightgrey)
![Status](https://img.shields.io/badge/status-field--tested-brightgreen)

</div>

---

> [!WARNING]
> **Use only on hardware you own.** Flashing firmware can permanently **brick** a device.
> These are personal recovery notes shared for educational purposes. Read each guide fully,
> take a backup first, and proceed at your own risk.

---

## 📋 Table of Contents

- [What's inside](#-whats-inside)
- [Project guides](#-project-guides)
- [Quick start](#-quick-start-friends-laptop)
- [Repository structure](#-repository-structure)
- [What's intentionally not included](#-whats-intentionally-not-included)
- [Toolbox](#-toolbox)
- [Disclaimer](#-disclaimer)

---

## 🔎 What's inside

Each folder is one device project — how to **discover it, get root/SSH, flash OpenWrt, or
unlock & debloat it** — written step by step, exactly how it was done in the field. Guides,
scripts, and findings only. No firmware blobs, no personal data.

---

## 📦 Project guides

<table>
<tr>
<th align="left">Project</th>
<th align="left">Device</th>
<th align="left">What you'll do</th>
</tr>

<tr>
<td><a href="airtel-extender/"><code>airtel-extender</code></a></td>
<td>OpenWrt router as an Airtel Wi-Fi extender</td>
<td>Diagnose a dead uplink → repair → add SQM, ad-blocking, a Wi-Fi watchdog, and Tailscale remote access</td>
</tr>

<tr>
<td><a href="nokia-g2425g/"><code>nokia-g2425g</code></a></td>
<td>Nokia G-2425G-A ONT (EcoNet EN7528)</td>
<td>Enable SSH → gain root → back up all MTD partitions → flash OpenWrt</td>
</tr>

<tr>
<td><a href="jcow414/"><code>jcow414</code></a></td>
<td>JioFiber JCOW414 (EN7528, MIPS)</td>
<td>Root unlock → full partition backup → OpenWrt → run as a wireless extender</td>
</tr>

<tr>
<td><a href="jio-stb-jmsb200a/"><code>jio-stb-jmsb200a</code></a></td>
<td>Jio Set-Top Box JMSB200A <br><sub>(32-bit <code>armeabi-v7a</code>)</sub></td>
<td>Enable network ADB → sideload a custom launcher &amp; apps → remove ads, telemetry &amp; auto-updates</td>
</tr>

<tr>
<td><a href="jodu51642-odu/"><code>jodu51642-odu</code></a></td>
<td>Jio AirFiber outdoor unit (ODU)</td>
<td>Power a scrap ODU via PoE and probe it from a PC — <b>finding:</b> no network login/admin exists (it only pairs with Jio's own IDU); only USB-C / UART debug remain</td>
</tr>

</table>

> 💡 Open any project folder and read its `README.md` or `PHASE*.md` — that's the real guide.

---

## 🚀 Quick start (friend's laptop)

**1. Clone the repo**

```bash
git clone https://github.com/niteshpawar97/openwrt-device-recovery.git
cd openwrt-device-recovery
```

**2. Install the tools you need** (depends on the project — see [Toolbox](#-toolbox))

**3. Set your own credentials** — nothing is hardcoded. Where a script needs them:

```bash
cp nokia-g2425g/scripts/creds.env.example nokia-g2425g/scripts/creds.env
# edit creds.env → your device's IP / user / password
```

> `creds.env` is git-ignored, so your secrets never get committed.

**4. Open your device's folder and follow its guide.** Wherever you see a placeholder like
`<UPLINK_SSID>`, `<...PASSWORD>`, `x.x.x.x`, or `admin/admin`, swap in your own values.

---

## 🗂 Repository structure

```
openwrt-device-recovery/
├── README.md                  ← you are here
├── .gitignore                 ← blocks secrets, binaries & backups
│
├── airtel-extender/           OpenWrt extender: diagnose → repair → harden
│   ├── PHASE1_FINDINGS.md          discovery & root-cause
│   ├── PHASE2_3_DIAGNOSIS.md       Wi-Fi uplink diagnosis
│   ├── PHASE4_6_REPAIR_VERIFY.md   the fix + verification
│   ├── watchdog/                   auto-reconnect Wi-Fi watchdog
│   ├── tailscale/                  remote access install/uninstall
│   └── extender2/                  spare-unit clone & swap guide
│
├── nokia-g2425g/              Nokia ONT → OpenWrt
│   ├── PHASE1..4_*.md              discovery → SSH → root → OpenWrt
│   ├── scripts/                    backup, ssh helpers, installer (Python)
│   ├── tools/cfgtool.py            config decrypt/encrypt helper
│   └── openwrt_install/            install scripts (no firmware blobs)
│
├── jcow414/                   JioFiber JCOW414 → OpenWrt
│   ├── JCOW414_FINDINGS.md
│   ├── RECOVERY.md
│   └── RECOVERY_SET_MANIFEST.md
│
├── jio-stb-jmsb200a/          Jio STB ADB unlock + debloat
│   └── README.md
│
└── jodu51642-odu/             Jio AirFiber ODU
    ├── README.md
    └── scripts/                    discovery (PowerShell)
```

---

## 🚫 What's intentionally *not* included

To keep this repo safe to share and small to clone, the following are **excluded by design**
(see [`.gitignore`](.gitignore)):

| Excluded | Why | Get it from |
| :--- | :--- | :--- |
| Firmware images (`.bin`, `.img`, `.trx`) | Size + licensing; device-specific | Official OpenWrt / vendor links in each guide |
| App packages (`.apk`) | Size + copyright | Official app sources (links in STB guide) |
| Device backups (MTD dumps, `config.xml`/`.cfg`) | Unique per device; contain keys | Take **your own** backup (guides show how) |
| Serial numbers & MAC addresses | Personal identifiers | — (replaced with `<SERIAL>` / `xx:xx:...`) |
| Wi-Fi passwords & SSIDs | Secrets | — (replaced with placeholders) |
| `creds.env`, SSH keys, logs | Secrets / noise | Create your own from `.example` |

---

## 🧰 Toolbox

Install per project:

| Tool | Used for | Download |
| :--- | :--- | :--- |
| **SSH / SCP** | Router & OpenWrt projects | Built into Windows / Git Bash |
| **Python 3** (`pip install paramiko`) | Nokia helper scripts | [python.org](https://www.python.org/downloads/) |
| **ADB (platform-tools)** | Jio STB | [developer.android.com](https://developer.android.com/tools/releases/platform-tools) |
| **Git for Windows** | Bash terminal on Windows | [gitforwindows.org](https://gitforwindows.org/) |
| **PowerShell** | `.ps1` discovery scripts | Built into Windows |

> `.sh` scripts run in Git Bash or directly on the OpenWrt box. `.ps1` scripts run on Windows.

---

## ⚖️ Disclaimer

This repository documents work done on the author's **own** devices for learning and
personal recovery. It is **not** affiliated with Nokia, Reliance Jio, Airtel, or any other
vendor. Rooting or flashing may void your warranty or violate your service agreement —
know your local rules. The author assumes **no liability** for any damage, data loss, or
bricked hardware. **You are responsible for what you do with it.**

<div align="center">
<sub>Made with curiosity 🔧 · Personal recovery notes archive</sub>
</div>
