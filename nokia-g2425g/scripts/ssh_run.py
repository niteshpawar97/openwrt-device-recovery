#!/usr/bin/env python3
# Robust SSH runner for the stock Nokia (dropbear + possible restricted CLI).
# Reads creds from scripts/creds.env (HOST/USER/PASS). Tries exec_command first,
# then falls back to an interactive shell so menu/CLI shells still give output.
# Usage: python -I scripts/ssh_run.py "cmd1" "cmd2" ...
#        (no args -> a default diagnostics batch)
import sys, os, time, paramiko

here = os.path.dirname(os.path.abspath(__file__))
creds = {}
with open(os.path.join(here, 'creds.env')) as f:
    for line in f:
        line = line.strip()
        if line and '=' in line and not line.startswith('#'):
            k, v = line.split('=', 1)
            creds[k.strip()] = v.strip()

HOST = creds.get('HOST', '192.168.1.1')
PORT = int(creds.get('PORT', '22'))
USER = creds.get('USER', 'telecomadmin')
PASS = creds.get('PASS', '')

cmds = sys.argv[1:] or [
    'id', 'whoami', 'uname -a', 'cat /proc/version',
    'cat /proc/cpuinfo', 'cat /proc/mtd', 'ls -la /', 'busybox 2>&1 | head -3',
    'cat /proc/sys/kernel/hostname',
]

import socket as _sock
def _make_sock(host, port):
    # IPv6 link-local with scope (fe80::1%5) needs a hand-built socket on Windows
    if '%' in host:
        addr, scope = host.split('%', 1)
        s = _sock.socket(_sock.AF_INET6, _sock.SOCK_STREAM)
        s.settimeout(15)
        s.connect((addr, port, 0, int(scope)))
        return s
    return None

cli = paramiko.SSHClient()
cli.set_missing_host_key_policy(paramiko.AutoAddPolicy())
_s = _make_sock(HOST, PORT)
cli.connect(HOST.split('%')[0] if _s else HOST, port=PORT, username=USER, password=PASS,
            look_for_keys=False, allow_agent=False, timeout=15,
            banner_timeout=15, auth_timeout=20, sock=_s)

# Save host key fingerprint
try:
    hk = cli.get_transport().get_remote_server_key()
    print('## host key:', hk.get_name(), hk.get_base64()[:40], '...')
except Exception as e:
    print('## host key read failed:', e)

def try_exec(cmd):
    try:
        stdin, stdout, stderr = cli.exec_command(cmd, timeout=12)
        out = stdout.read().decode('utf-8', 'replace')
        err = stderr.read().decode('utf-8', 'replace')
        return out, err, True
    except Exception as e:
        return '', str(e), False

print('\n===== exec_command mode =====')
exec_ok = False
for c in cmds:
    out, err, ok = try_exec(c)
    print('\n$ ' + c)
    if out.strip():
        exec_ok = True
        print(out.rstrip())
    if err.strip():
        print('[stderr] ' + err.rstrip())

if not exec_ok:
    print('\n===== exec gave nothing; interactive shell mode =====')
    chan = cli.invoke_shell(width=200, height=60)
    time.sleep(2.0)

    def drain():
        data = b''
        t = time.time()
        while time.time() - t < 3.0:
            if chan.recv_ready():
                data += chan.recv(65535)
                t = time.time()
            else:
                time.sleep(0.2)
        return data.decode('utf-8', 'replace')

    print('--- initial banner/prompt ---')
    print(drain())
    for c in cmds:
        chan.send(c + '\n')
        time.sleep(1.2)
        print('\n$ ' + c)
        print(drain())
    chan.close()

cli.close()
