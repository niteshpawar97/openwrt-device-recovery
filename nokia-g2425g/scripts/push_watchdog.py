#!/usr/bin/env python3
# Push wwan-watchdog files to the Nokia OpenWrt via SSH (no base64/sftp on device).
# Writes files with a quoted heredoc so nothing is expanded or re-quoted.
import os, socket, paramiko

HOST = os.environ.get('OWRT_HOST', '192.168.4.1')
PORT = int(os.environ.get('OWRT_PORT', '22'))
PASS = os.environ.get('OWRT_PASS', 'admin')
HERE = os.path.dirname(os.path.abspath(__file__))

FILES = [
    (os.path.join(HERE, 'wwan-watchdog.sh'),   '/usr/bin/wwan-watchdog.sh'),
    (os.path.join(HERE, 'wwan-watchdog.init'), '/etc/init.d/wwan-watchdog'),
]
DELIM = 'WWAN__HEREDOC__EOF__9f3a'

def run(t, cmd):
    ch = t.open_session(); ch.settimeout(120); ch.exec_command(cmd)
    out = ch.makefile().read().decode('utf-8', 'replace')
    err = ch.makefile_stderr().read().decode('utf-8', 'replace')
    rc = ch.recv_exit_status()
    return rc, out, err

sk = socket.create_connection((HOST, PORT), timeout=20)
t = paramiko.Transport(sk); t.start_client(timeout=20)
t.auth_password('root', PASS)
if not t.is_authenticated():
    raise SystemExit('auth failed')

for local, remote in FILES:
    with open(local, 'r', newline='') as f:
        content = f.read().replace('\r\n', '\n')
    if DELIM in content:
        raise SystemExit('delimiter clash in ' + local)
    cmd = "cat > %s << '%s'\n%s\n%s\nchmod +x %s" % (remote, DELIM, content, DELIM, remote)
    rc, out, err = run(t, cmd)
    print('WROTE %s  rc=%d %s' % (remote, rc, err.strip()))

# enable + start + verify
rc, out, err = run(t,
    "/etc/init.d/wwan-watchdog enable; /etc/init.d/wwan-watchdog restart; sleep 4; "
    "echo '-- files --'; ls -la /usr/bin/wwan-watchdog.sh /etc/init.d/wwan-watchdog; "
    "echo '-- enabled --'; ls /etc/rc.d/S97wwan-watchdog 2>/dev/null || echo 'NOT enabled'; "
    "echo '-- running --'; ps w | grep -v grep | grep wwan-watchdog.sh; "
    "echo '-- log --'; logread | grep wwan-watchdog | tail -6")
print(out.rstrip())
if err.strip():
    print('[stderr] ' + err.rstrip())
t.close()
