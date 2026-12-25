#!/usr/bin/env python3
# Stream every /dev/mtdN from the stock Nokia to backup/mtd/ and verify sha256
# (local vs device). No device-side staging (RAM is tiny). Reads scripts/creds.env.
import os, sys, time, hashlib, socket as _sock, paramiko

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.dirname(here)
outdir = os.path.join(root, 'backup', 'mtd')
os.makedirs(outdir, exist_ok=True)

creds = {}
with open(os.path.join(here, 'creds.env')) as f:
    for line in f:
        line = line.strip()
        if '=' in line and not line.startswith('#'):
            k, v = line.split('=', 1); creds[k.strip()] = v.strip()
HOST = creds['HOST']; PORT = int(creds.get('PORT', '22'))
USER = creds['USER']; PASS = creds['PASS']

def make_sock():
    if '%' in HOST:
        addr, scope = HOST.split('%', 1)
        s = _sock.socket(_sock.AF_INET6, _sock.SOCK_STREAM)
        s.settimeout(30); s.connect((addr, PORT, 0, int(scope)))
        return s, addr
    return None, HOST

sk, addr = make_sock()
cli = paramiko.SSHClient(); cli.set_missing_host_key_policy(paramiko.AutoAddPolicy())
cli.connect(addr, port=PORT, username=USER, password=PASS, look_for_keys=False,
            allow_agent=False, timeout=30, banner_timeout=30, auth_timeout=30, sock=sk)

# read /proc/mtd
_, o, _ = cli.exec_command('cat /proc/mtd', timeout=15)
parts = []
for line in o.read().decode().splitlines():
    if line.startswith('mtd'):
        dev, size, erase, name = line.split(None, 3)
        n = int(dev[3:].rstrip(':'))
        parts.append((n, int(size, 16), name.strip().strip('"')))

# small (critical per-unit data) first, then by size
order = sorted(parts, key=lambda p: p[1])
print('backup order:', [f'mtd{n}({nm})' for n, _, nm in order])

manifest = []
for n, size, name in order:
    safe = name.replace('/', '_')
    path = os.path.join(outdir, f'mtd{n}_{safe}.bin')
    print(f'\n== mtd{n} {name} {size} bytes -> {os.path.basename(path)}')
    t0 = time.time()
    ch = cli.get_transport().open_session(); ch.settimeout(120)
    ch.exec_command(f'cat /dev/mtd{n}')
    h = hashlib.sha256(); got = 0
    with open(path, 'wb') as fo:
        while True:
            try:
                data = ch.recv(65536)
            except _sock.timeout:
                break
            if not data:
                if ch.exit_status_ready() and not ch.recv_ready():
                    break
                continue
            fo.write(data); h.update(data); got += len(data)
    ch.close()
    local = h.hexdigest()
    # device-side hash
    _, o2, _ = cli.exec_command(f'sha256sum /dev/mtd{n}', timeout=180)
    dev = o2.read().decode().split()[0] if True else ''
    ok = (got == size) and (local == dev)
    dt = time.time() - t0
    print(f'   got {got}/{size} bytes  local={local[:16]}  dev={dev[:16]}  MATCH={ok}  {dt:.1f}s')
    manifest.append((f'mtd{n}', name, size, got, local, dev, ok))

cli.close()

with open(os.path.join(outdir, 'MANIFEST.txt'), 'w') as mf:
    mf.write('part\tname\tsize\tgot\tlocal_sha256\tdevice_sha256\tmatch\n')
    for row in sorted(manifest, key=lambda r: int(r[0][3:])):
        mf.write('\t'.join(str(x) for x in row) + '\n')

allok = all(r[6] for r in manifest)
print('\n==== ALL VERIFIED OK ====' if allok else '\n!!!! SOME MISMATCH - CHECK MANIFEST !!!!')
sys.exit(0 if allok else 2)
