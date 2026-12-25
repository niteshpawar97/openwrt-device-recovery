import socket, time, sys
host=sys.argv[1]; port=int(sys.argv[2]); scope=int(sys.argv[3]) if len(sys.argv)>3 else 0
deadline=time.time()+150
while time.time()<deadline:
    try:
        s=socket.socket(socket.AF_INET6, socket.SOCK_STREAM)
        s.settimeout(3)
        s.connect((host,port,0,scope))
        data=s.recv(40); s.close()
        print("OPEN banner=%r"%data[:40]); sys.exit(0)
    except Exception:
        try: s.close()
        except: pass
        time.sleep(4)
print("still down after 150s"); sys.exit(1)
