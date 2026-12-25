#!/usr/bin/env python3
# Full OpenWrt config backup of the Nokia (192.168.4.1) -> project backup/ folder.
# Ensures the custom watchdog files are included via /etc/sysupgrade.conf.
import os, socket, hashlib, paramiko, datetime

HOST, PORT, PASS = '192.168.4.1', 22, 'admin'
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'backup',
                   'nokia_openwrt_config_%s.tar.gz' % datetime.date.today().isoformat())

EXTRA = [
    '/usr/bin/wwan-watchdog.sh',
    '/etc/init.d/wwan-watchdog',
]

def run(t, cmd, binary=False):
    ch = t.open_session(); ch.settimeout(180); ch.exec_command(cmd)
    if binary:
        data = ch.makefile('rb').read(); ch.recv_exit_status(); return data
    out = ch.makefile().read().decode('utf-8', 'replace')
    err = ch.makefile_stderr().read().decode('utf-8', 'replace')
    return ch.recv_exit_status(), out, err

sk = socket.create_connection((HOST, PORT), timeout=20)
t = paramiko.Transport(sk); t.start_client(timeout=20)
t.auth_password('root', PASS)
if not t.is_authenticated():
    raise SystemExit('auth failed')

# 1) make sure extra files are tracked by sysupgrade
for p in EXTRA:
    run(t, "grep -qxF '%s' /etc/sysupgrade.conf 2>/dev/null || echo '%s' >> /etc/sysupgrade.conf" % (p, p))
rc, conf, e = run(t, "cat /etc/sysupgrade.conf | grep -v '^#' | grep -v '^$'")
print('sysupgrade.conf tracked extras:')
print(conf.rstrip() or '(default list only)')

# 2) create backup
rc, o, e = run(t, 'sysupgrade -b /tmp/cfg_backup.tar.gz 2>&1; echo RC=$?')
print('-- sysupgrade -b --'); print((o + e).rstrip())

# 3) device-side sha + listing
rc, dsha, e = run(t, 'sha256sum /tmp/cfg_backup.tar.gz')
rc, lst, e = run(t, 'tar tzf /tmp/cfg_backup.tar.gz 2>/dev/null | wc -l; echo ---; tar tzf /tmp/cfg_backup.tar.gz 2>/dev/null | grep -E \"wwan-watchdog|config/(network|wireless|firewall|dhcp|system|luci)\" | head -20')

# 4) pull bytes
blob = run(t, 'cat /tmp/cfg_backup.tar.gz', binary=True)
with open(OUT, 'wb') as f:
    f.write(blob)
local_sha = hashlib.sha256(blob).hexdigest()

# 5) cleanup device temp
run(t, 'rm -f /tmp/cfg_backup.tar.gz')
t.close()

print('\n== SAVED ==', os.path.abspath(OUT), '(%d bytes)' % len(blob))
print('device sha256:', dsha.split()[0] if dsha.strip() else '?')
print('local  sha256:', local_sha)
print('MATCH' if dsha.strip() and dsha.split()[0] == local_sha else 'MISMATCH!')
print('\n-- files in backup (count + key ones) --')
print(lst.rstrip())
