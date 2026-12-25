#!/usr/bin/env python3
# Push argon.apk to Jio and DRY-RUN (simulate) the install. No changes made.
import os, socket, paramiko, sys

DST = ('192.168.2.1', 22, 'admin')
APK = r"C:\Users\user\AppData\Local\Temp\claude\s\089292417143\scratchpad\argon\argon.apk"

def conn(host, port, pw):
    sk = socket.create_connection((host, port), timeout=20)
    t = paramiko.Transport(sk); t.start_client(timeout=20)
    t.auth_password('root', pw)
    if not t.is_authenticated():
        raise SystemExit('auth failed ' + host)
    return t

def run(t, cmd):
    ch = t.open_session(); ch.settimeout(180); ch.exec_command(cmd)
    out = ch.makefile().read().decode('utf-8', 'replace')
    err = ch.makefile_stderr().read().decode('utf-8', 'replace')
    return ch.recv_exit_status(), out, err

t = conn(*DST)
# push binary
with open(APK, 'rb') as f:
    blob = f.read()
ch = t.open_session(); ch.settimeout(120)
ch.exec_command('cat > /tmp/argon.apk && echo OK')
ch.sendall(blob); ch.shutdown_write()
out = ch.makefile().read().decode(); ch.recv_exit_status()
rc, o, e = run(t, 'ls -la /tmp/argon.apk')
print('PUSHED:', o.strip())

# DRY RUN
rc, o, e = run(t, 'apk add --allow-untrusted --simulate /tmp/argon.apk 2>&1')
print('--- SIMULATE (rc=%d) ---' % rc)
print((o + e).strip())
t.close()
