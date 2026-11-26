"""Bench receiver for issue #109 (run on the ground-station PC, Windows or Linux).

Joins the competition multicast group and stores every UDP datagram exactly as
it arrived: the payload bytes in recv.ts (raw MPEG-TS, no remux, so the
continuity counters survive) and one line per datagram in arrivals.csv
(arrival time, byte offset, length). Run it before the sender and stop it with
Ctrl+C after the sender has finished. Python standard library only.

    python receive.py SESSION_DIR --iface-ip 192.168.1.10
"""
import argparse
import os
import socket
import struct
import time


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("session")
    ap.add_argument("--group", default="235.10.10.10")
    ap.add_argument("--port", type=int, default=10029)
    ap.add_argument("--iface-ip", default="0.0.0.0", help="IP of the network card that faces the LiteBeam")
    ap.add_argument("--seconds", type=float, default=0, help="stop after this many seconds (0 = until Ctrl+C)")
    a = ap.parse_args()
    out = os.path.join(a.session, "receiver")
    os.makedirs(out, exist_ok=True)

    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF, 8 * 1024 * 1024)
    s.bind(("", a.port))
    mreq = struct.pack("4s4s", socket.inet_aton(a.group), socket.inet_aton(a.iface_ip))
    s.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, mreq)
    s.settimeout(0.5)

    t0 = time.time()
    n = off = 0
    with open(os.path.join(out, "recv.ts"), "wb") as ts, open(os.path.join(out, "arrivals.csv"), "w") as log:
        log.write("t_unix_s,offset_bytes,length_bytes\n")
        with open(os.path.join(out, "receiver.json"), "w") as meta:
            meta.write('{"tool": "scripts/video_bench/receive.py", "group": "%s", "port": %d, "iface_ip": "%s", "started_unix_s": %.6f, "rcvbuf": %d}\n'
                       % (a.group, a.port, a.iface_ip, t0, s.getsockopt(socket.SOL_SOCKET, socket.SO_RCVBUF)))
        try:
            while not a.seconds or time.time() - t0 < a.seconds:
                try:
                    data = s.recv(65536)
                except socket.timeout:
                    continue
                t = time.time()
                ts.write(data)
                log.write(f"{t:.6f},{off},{len(data)}\n")
                off += len(data)
                n += 1
                if n % 5000 == 0:
                    print(f"{n} datagrams, {off / 1e6:.1f} MB", flush=True)
        except KeyboardInterrupt:
            pass
    print(f"stopped: {n} datagrams, {off} bytes -> {out}")


if __name__ == "__main__":
    main()
