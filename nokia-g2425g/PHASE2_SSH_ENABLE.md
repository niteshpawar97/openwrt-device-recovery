# Phase 2 — Enable SSH on stock Nokia G-2425G-A (2026-12-11)

Goal: get a root shell on stock firmware (needed before flashing OpenWrt).

## Done
- Logged into stock web UI with `admin`/`admin` (Airtel-branded G-2425G-A).
- Exported config via Maintenance > Backup and Restore > Export → `backup/config.cfg`.
- Pristine copy: `backup/config.ORIGINAL.cfg` (sha256 `cb57a72a...`).
- Tool: `tools/cfgtool.py` (rajkosto gist, G2425 PKCS password built in). Needs `pycryptodome` (installed).
- Decrypted: `backup/config.decrypted.xml` (command: `python -I ../tools/cfgtool.py -u config.cfg`).

## Credentials found in the stock config (device-local; keep private)
| Account | User / Pass | Where |
|---|---|---|
| Superuser (privileged) | `telecomadmin` / `nE7jA%5m` | ctcAccount, Enable=True |
| Web/admin | `admin` / `admin` | WebAccount / LoginCfg |
| Support | `support` / `support` | LoginCfg |
| User | `user` / `user` | LoginCfg |
| Telnet (in cfg) | `admin` / `admin`, port 23, TelnetEnable=true | X_ASB mgmt block |

## The change (ONE line)
`backup/config.modified.xml` line 218:
```
- <X_ASB_COM_EnableSSHAccessSwitch ... v="false">
+ <X_ASB_COM_EnableSSHAccessSwitch ... v="true">
```
Nothing else changed (verified: `diff` ignoring CR/LF shows only line 218).

Repacked → `backup/config_SSH_ENABLED.cfg` (sha256 `e81702fc...`).
Repack cmd: `python -I ../tools/cfgtool.py -pleS23l7nZm47XyMGs6y6oJpN9CR4nbfIZHJ4VRwp7HcdV6o2YvUmeNYFlz08Otwz78 config.modified.xml 0xffffffff`
Roundtrip verified: re-unpacking config_SSH_ENABLED.cfg gives back exactly config.modified.xml (SSH=true, rest identical).

## NEXT (needs user approval — this changes the router)
1. Web UI → Maintenance > Backup and Restore > **Select File** = `backup/config_SSH_ENABLED.cfg` → **Import**. Box applies/reboots.
2. SSH in (stock dropbear wants old algos):
   `ssh -o KexAlgorithms=+diffie-hellman-group1-sha1 -o HostKeyAlgorithms=+ssh-rsa -o PubkeyAcceptedAlgorithms=+ssh-rsa telecomadmin@192.168.1.1`
   (or `...@fe80::1%5`; password `nE7jA%5m`). Try `admin`/`admin` too.
3. Confirm it is a real root shell (`id`, `cat /proc/mtd`). If only a restricted CLI, find shell escape.
4. Then Phase 3: dump all mtd partitions → `backup/mtd/`, then run dtechterminal installer.

## Rollback
Re-import `backup/config.ORIGINAL.cfg`, or Maintenance > Factory Default.
