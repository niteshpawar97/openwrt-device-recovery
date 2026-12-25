#!/usr/bin/env python3
# Interactive CLI explorer for the stock Nokia restricted shell.
# ONE connection. Sends each line from argv (or a default probe set),
# waits, and prints everything received. Reads creds from scripts/creds.env.
import sys, os, time, paramiko

here = os.path.dirname(os.path.abspath(__file__))
creds = {}
with open(os.path.join(here, 'creds.env')) as f:
    for line in f:
        line = line.strip()
        if '=' in line and not line.startswith('#'):
            k, v = line.split('=', 1); creds[k.strip()] = v.strip()

HOST = creds.get('HOST', '192.168.1.1'); PORT = int(creds.get('PORT', '22'))
USER = creds.get('USER', 'admin'); PASS = creds.get('PASS', 'admin')

# lines to send; use literal '\n' separation via argv, else default probes
probes = sys.argv[1:] or ['?', 'help']

c = paramiko.SSHClient(); c.set_missing_host_key_policy(paramiko.AutoAddPolicy())
c.connect(HOST, port=PORT, username=USER, password=PASS,
          look_for_keys=False, allow_agent=False, timeout=15,
          banner_timeout=15, auth_timeout=20)
print('== AUTH OK as %s ==' % USER)
chan = c.invoke_shell(width=220, height=200)
time.sleep(2.0)

def drain(seconds=3.0):
    data = b''; t = time.time()
    while time.time() - t < seconds:
        if chan.recv_ready():
            data += chan.recv(65535); t = time.time()
        else:
            time.sleep(0.15)
    return data.decode('utf-8', 'replace')

print('==== INITIAL ====')
print(drain(3.0))
for p in probes:
    chan.send(p + '\n')
    time.sleep(1.5)
    print('\n==== SENT: %r ====' % p)
    print(drain(3.0))

chan.close(); c.close()
