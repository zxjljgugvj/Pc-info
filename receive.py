import socket
import struct
import os
import hashlib

# Must match send.py
TOKEN = b"GLIB-UDP-2026"
CHUNK = 1200
MAGIC = b"GFT1"
PORT = 9000

def make_packet(kind, seq=0, data=b""):
    return MAGIC + kind + TOKEN + struct.pack("!I", seq) + data

def main():
    os.makedirs("received", exist_ok=True)
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.bind(("0.0.0.0", PORT))
    print(f"Listening on UDP {PORT}...")
    print("Configure playit UDP tunnel -> localhost:9000")
    print()

    f = None
    expected = 0
    hasher = hashlib.sha256()
    filename = None
    size = 0
    received = 0
    peer = None

    while True:
        data, addr = s.recvfrom(4096)
        if len(data) < 13 or data[:4] != MAGIC or data[5:5+len(TOKEN)] != TOKEN:
            continue

        kind = data[4:5]
        off = 5 + len(TOKEN)
        seq = struct.unpack("!I", data[off:off+4])[0]
        payload = data[off+4:]

        if kind == b"H":
            if f:
                f.close()
            nlen = struct.unpack("!H", payload[:2])[0]
            filename = os.path.basename(payload[2:2+nlen].decode("utf-8", "replace"))
            size = struct.unpack("!Q", payload[2+nlen:10+nlen])[0]
            out = os.path.join("received", filename)
            f = open(out, "wb")
            expected = 0
            received = 0
            hasher = hashlib.sha256()
            peer = addr
            s.sendto(make_packet(b"A", 0), addr)
            print(f"Receiving: {filename} ({size} bytes)")

        elif kind == b"D" and f and addr == peer:
            if seq == expected:
                ln = struct.unpack("!H", payload[:2])[0]
                chunk = payload[2:2+ln]
                f.write(chunk)
                hasher.update(chunk)
                received += len(chunk)
                s.sendto(make_packet(b"A", seq), addr)
                expected += 1
                print(f"\rReceived: {received}/{size} bytes ({received*100/size:.1f}%)", end="")
            elif seq < expected:
                s.sendto(make_packet(b"A", seq), addr)

        elif kind == b"F" and f and addr == peer:
            digest = payload
            f.flush()
            f.close()
            f = None
            ok = hasher.digest() == digest and received == size
            s.sendto(make_packet(b"A", seq), addr)
            print()
            print("SUCCESS: file verified." if ok else "ERROR: SHA-256 verification failed.")
            print("Saved in received/")
            peer = None

if __name__ == "__main__":
    main()
