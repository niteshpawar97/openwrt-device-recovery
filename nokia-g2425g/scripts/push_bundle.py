#!/usr/bin/env python3
# Push the OpenWrt installer bundle to the box /flash and verify sha256 on both ends.
import os, sys, hashlib, socket as _sock, paramiko

here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
src = os.path.join(root, 'openwrt_install')
remote_dir = '/flash/g2425g/bundle'
files = ['slotcompose', 'slotwrite', 'bootflag', 'SHA256SUMS',
         'openwrt-econet-en7528-nokia_g-2425g-squashfs-factory.bin']

creds = {}
with open(os.path.join(here, 'creds.env')) as f:
    for line in f:
        line = line.strip()
        if '=' in line and not line.startswith('#'):
            k, v = line.split('=', 1); creds[k.strip()] = v.strip()
HOST = creds['HOST']; PORT = int(creds.get('PORT', '22')); USER = creds['USER']; PASS = creds['PASS']

def make_sock():
    if '%' in HOST:
        a, s = HOST.split('%', 1)
        so = _sock.socket(_sock.AF_INET6, _sock.SOCK_STREAM); so.settimeout(30)
        so.connect((a, PORT, 0, int(s))); return so, a
    return None, HOST

sk, addr = make_sock()
cli = paramiko.SSHClient(); cli.set_missing_host_key_policy(paramiko.AutoAddPolicy())
cli.connect(addr, port=PORT, username=USER, password=PASS, look_for_keys=False,
            allow_agent=False, timeout=30, banner_timeout=30, auth_timeout=30, sock=sk)

def run(cmd, t=60):
    _, o, e = cli.exec_command(cmd, timeout=t)
    return o.read().decode('utf-8','replace'), e.read().decode('utf-8','replace')

run('mkdir -p %s' % remote_dir)
allok = True
for fn in files:
    p = os.path.join(src, fn)
    data = open(p, 'rb').read()
    local = hashlib.sha256(data).hexdigest()
    ch = cli.get_transport().open_session(); ch.settimeout(180)
    ch.exec_command('cat > %s/%s' % (remote_dir, fn))
    ch.sendall(data); ch.shutdown_write()
    # wait for completion
    while not ch.exit_status_ready():
        if ch.recv_ready(): ch.recv(4096)
        else: pass
    ch.recv_exit_status(); ch.close()
    out, _ = run('sha256sum %s/%s' % (remote_dir, fn), t=120)
    dev = out.split()[0] if out.split() else ''
    ok = (dev == local)
    allok = allok and ok
    print('%-55s %d bytes  MATCH=%s' % (fn, len(data), ok))
    if not ok:
        print('   local=%s dev=%s' % (local, dev))

print('\nALL PUSHED & VERIFIED' if allok else '\n!!! MISMATCH !!!')
cli.close()
sys.exit(0 if allok else 2)
