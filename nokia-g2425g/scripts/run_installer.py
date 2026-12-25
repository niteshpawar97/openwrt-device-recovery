#!/usr/bin/env python3
# Upload install.sh to the box, then run it (-y) streaming output live until the
# box reboots (channel closes). Reads scripts/creds.env.
import os, sys, time, socket as _sock, paramiko

here = os.path.dirname(os.path.abspath(__file__)); root = os.path.dirname(here)
install_sh = os.path.join(root, 'openwrt_install', 'install.sh')
remote_work = '/flash/g2425g'
remote_bundle = '/flash/g2425g/bundle'
remote_sh = '/flash/g2425g/install.sh'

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

# upload install.sh
data = open(install_sh, 'rb').read()
ch = cli.get_transport().open_session(); ch.settimeout(60)
ch.exec_command('cat > %s' % remote_sh)
ch.sendall(data); ch.shutdown_write()
while not ch.exit_status_ready():
    if ch.recv_ready(): ch.recv(4096)
ch.recv_exit_status(); ch.close()
print('uploaded install.sh (%d bytes)' % len(data)); sys.stdout.flush()

cmd = 'sh %s -y --bundle %s --work %s 2>&1' % (remote_sh, remote_bundle, remote_work)
print('RUN:', cmd); sys.stdout.flush()
ch = cli.get_transport().open_session(); ch.settimeout(300); ch.get_pty()
ch.exec_command(cmd)
buf = b''
last = time.time()
while True:
    try:
        if ch.recv_ready():
            d = ch.recv(65536)
            if not d: break
            sys.stdout.buffer.write(d); sys.stdout.flush(); last = time.time()
        elif ch.exit_status_ready() and not ch.recv_ready():
            break
        else:
            if time.time() - last > 240:
                print('\n[no output 240s - assuming reboot/disconnect]'); break
            time.sleep(0.3)
    except _sock.timeout:
        print('\n[socket timeout - box likely rebooting]'); break
    except Exception as e:
        print('\n[stream ended: %s]' % e); break
try:
    print('\n[exit status: %s]' % ch.recv_exit_status())
except Exception:
    pass
cli.close()
