#!/usr/bin/env python3
# Run commands on freshly-booted OpenWrt (root, no password -> SSH 'none' auth).
# Usage: python -I scripts/owrt.py "cmd1" "cmd2" ...
#   env OWRT_HOST (default 192.168.1.254), OWRT_PASS (if a password is set, uses password auth)
import os, sys, socket, paramiko

HOST = os.environ.get('OWRT_HOST', '192.168.1.254')
PORT = int(os.environ.get('OWRT_PORT', '22'))
PASS = os.environ.get('OWRT_PASS', '')
cmds = sys.argv[1:] or ['uname -a']

def connect():
    if '%' in HOST:
        a, sc = HOST.split('%', 1)
        sk = socket.socket(socket.AF_INET6, socket.SOCK_STREAM); sk.settimeout(20)
        sk.connect((a, PORT, 0, int(sc)))
    else:
        sk = socket.create_connection((HOST, PORT), timeout=20)
    t = paramiko.Transport(sk); t.start_client(timeout=20)
    if PASS:
        t.auth_password('root', PASS)
    else:
        try:
            t.auth_none('root')
        except Exception:
            pass
    if not t.is_authenticated():
        raise SystemExit('auth failed (pass set? try OWRT_PASS)')
    return t

t = connect()
rc_all = 0
for c in cmds:
    ch = t.open_session(); ch.settimeout(120); ch.exec_command(c)
    out = ch.makefile().read().decode('utf-8', 'replace')
    err = ch.makefile_stderr().read().decode('utf-8', 'replace')
    rc = ch.recv_exit_status()
    print('\n$ ' + c)
    if out.strip():
        print(out.rstrip())
    if err.strip():
        print('[stderr] ' + err.rstrip())
    print('[rc=%d]' % rc)
    rc_all = rc_all or rc
t.close()
sys.exit(0)
