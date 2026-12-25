import socket, time, sys
deadline=time.time()+200
targets=[('192.168.1.254',22)]
while time.time()<deadline:
    for host,port in targets:
        try:
            s=socket.create_connection((host,port),timeout=3)
            s.settimeout(3); b=s.recv(60); s.close()
            print("UP %s:%d banner=%r"%(host,port,b[:50])); sys.exit(0)
        except Exception:
            pass
    time.sleep(4)
print("not up after 200s"); sys.exit(1)
