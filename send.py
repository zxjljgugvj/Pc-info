import socket
import struct
import sys
import os
import hashlib
import time

# Must match receive.py
TOKEN = b"GLIB-UDP-2026"
CHUNK = 1200
TIMEOUT = 2.0
MAGIC = b"GFT1"

def packet(kind, token, seq=0, data=b""):
    return MAGIC + kind + token + struct.pack("!I", seq) + data

def main():
    if len(sys.argv) != 4:
        print("Usage: send.py FILE HOST PORT")
        return 1

    path, host, port = sys.argv[1], sys.argv[2], int(sys.argv[3])
    size = os.path.getsize(path)
    name = os.path.basename(path)
    sha = hashlib.sha256()

    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.settimeout(TIMEOUT)
    addr = (host, port)

    # HELLO: filename length + filename + file size
    nb = name.encode("utf-8", "replace")[:240]
    hello = struct.pack("!H", len(nb)) + nb + struct.pack("!Q", size)
    while True:
        s.sendto(packet(b"H", TOKEN, 0, hello), addr)
        try:
            data, _ = s.recvfrom(2048)
            if data.startswith(MAGIC + b"A" + TOKEN):
                break
        except socket.timeout:
            print("Waiting for receiver... retrying")

    sent = 0
    seq = 0
    with open(path, "rb") as f:
        while True:
            chunk = f.read(CHUNK)
            if not chunk:
                break
            sha.update(chunk)
            body = struct.pack("!H", len(chunk)) + chunk
            while True:
                s.sendto(packet(b"D", TOKEN, seq, body), addr)
                try:
                    ack, _ = s.recvfrom(1024)
                    if ack == packet(b"A", TOKEN, seq):
                        break
                except socket.timeout:
                    print(f"Retry packet {seq}...")
            sent += len(chunk)
            print(f"\rSent: {sent}/{size} bytes ({sent*100/size:.1f}%)", end="")
            seq += 1

    digest = sha.digest()
    while True:
        s.sendto(packet(b"F", TOKEN, seq, digest), addr)
        try:
            ack, _ = s.recvfrom(1024)
            if ack == packet(b"A", TOKEN, seq):
                break
        except socket.timeout:
            pass

    print("\nDone!")
    s.close()

if __name__ == "__main__":
    raise SystemExit(main())
