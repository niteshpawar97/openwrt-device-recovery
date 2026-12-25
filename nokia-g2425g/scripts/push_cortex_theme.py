#!/usr/bin/env python3
# Copy ONLY the Cortex LuCI theme (skin) from the Nokia (source) to the Jio (target).
# Transfer is tar-over-SSH (binary, no base64/sftp needed). Backs up the target's
# luci config first. Reversible: set mediaurlbase back to bootstrap.
import os, socket, paramiko

SRC = ('192.168.4.1', 22, 'admin')   # Nokia (has Cortex)
DST = ('192.168.2.1', 22, 'admin')   # Jio AX6000
HERE = os.path.dirname(os.path.abspath(__file__))
BACKUP = os.path.join(HERE, '..', 'backup', 'jio_luci.BEFORE_cortex.uci')

# theme skin paths (relative to /) -- NOT the app/views
PATHS = [
    'www/luci-static/cortex',
    'www/luci-static/cortex-dark',
    'www/luci-static/cortex-light',
    'www/luci-static/resources/cortex',
    'www/luci-static/resources/menu-cortex.js',
    'usr/share/ucode/luci/template/themes/cortex',
    'usr/share/ucode/luci/template/themes/cortex-dark',
    'usr/share/ucode/luci/template/themes/cortex-light',
]

def conn(host, port, pw):
    sk = socket.create_connection((host, port), timeout=20)
    t = paramiko.Transport(sk); t.start_client(timeout=20)
    t.auth_password('root', pw)
    if not t.is_authenticated():
        raise SystemExit('auth failed on ' + host)
    return t

def run(t, cmd, want_bytes=False):
    ch = t.open_session(); ch.settimeout(180); ch.exec_command(cmd)
    if want_bytes:
        data = ch.makefile('rb').read()
        rc = ch.recv_exit_status()
        return rc, data
    out = ch.makefile().read().decode('utf-8', 'replace')
    err = ch.makefile_stderr().read().decode('utf-8', 'replace')
    rc = ch.recv_exit_status()
    return rc, out, err

src = conn(*SRC)
dst = conn(*DST)

# 1) BACKUP target luci config
rc, out, err = run(dst, 'uci export luci')
with open(BACKUP, 'w', newline='\n') as f:
    f.write(out)
print('BACKUP saved:', os.path.abspath(BACKUP), '(%d bytes)' % len(out))

# 2) PULL tar from source
tar_cmd = 'tar c -C / ' + ' '.join(PATHS)
rc, blob = run(src, tar_cmd, want_bytes=True)
print('PULLED tar from Nokia: rc=%d size=%d bytes' % (rc, len(blob)))
if rc != 0 or not blob:
    raise SystemExit('tar pull failed')

# 3) PUSH tar into target
ch = dst.open_session(); ch.settimeout(180)
ch.exec_command('tar x -C / && echo EXTRACT_OK')
ch.sendall(blob); ch.shutdown_write()
out = ch.makefile().read().decode('utf-8', 'replace')
err = ch.makefile_stderr().read().decode('utf-8', 'replace')
rc = ch.recv_exit_status()
print('PUSH extract to Jio: rc=%d %s %s' % (rc, out.strip(), ('ERR:' + err.strip()) if err.strip() else ''))

# 4) register themes + select Cortex + clear luci cache
setcmd = (
    "uci set luci.themes.Cortex='/luci-static/cortex'; "
    "uci set luci.themes.CortexDark='/luci-static/cortex-dark'; "
    "uci set luci.themes.CortexLight='/luci-static/cortex-light'; "
    "uci set luci.main.mediaurlbase='/luci-static/cortex'; "
    "uci commit luci; rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache* 2>/dev/null; "
    "echo '-- new theme cfg --'; uci show luci | grep -iE 'mediaurlbase|themes.Cortex'"
)
rc, out, err = run(dst, setcmd)
print(out.rstrip())
if err.strip():
    print('[stderr] ' + err.strip())

# 5) verify files landed
rc, out, err = run(dst, "ls -d /www/luci-static/cortex /usr/share/ucode/luci/template/themes/cortex 2>/dev/null; "
                        "du -sh /www/luci-static/cortex /www/luci-static/resources/cortex 2>/dev/null")
print('-- landed --'); print(out.rstrip())

src.close(); dst.close()
print('\nDONE. Revert: uci set luci.main.mediaurlbase=/luci-static/bootstrap; uci commit luci')
