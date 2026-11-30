import struct
import sys

path = sys.argv[1]
addr = int(sys.argv[2], 16) if len(sys.argv) > 2 else None

f = open(path, "rb")
hdr = f.read(32)
sig, ver, nstreams, dirrva, _ = struct.unpack("<IIIII", hdr[:20])
f.seek(dirrva)
streams = {}
for _ in range(nstreams):
    t, size, rva = struct.unpack("<III", f.read(12))
    streams.setdefault(t, []).append((size, rva))

size, mrva = streams[4][0]
n = struct.unpack("<I", open(path, "rb").read()[mrva:mrva + 4])[0]
print("modules", n, "stream size", size)

raw = open(path, "rb").read()
mods = []
for i in range(n):
    off = mrva + 4 + i * 108
    base, msize, ck, tds, namerva = struct.unpack("<QIIII", raw[off:off + 24])
    name = "?"
    if namerva and namerva < len(raw) - 4:
        ln = struct.unpack("<I", raw[namerva:namerva + 4])[0]
        name = raw[namerva + 4:namerva + 4 + ln].decode("utf-16-le", "replace")
    mods.append((base, msize, name))

if addr is not None:
    hit = [m for m in mods if m[0] <= addr < m[0] + m[1]]
    print("address 0x%x ->" % addr, "%s +0x%x" % (hit[0][2], addr - hit[0][0]) if hit else "no module")

for b, s, n_ in mods:
    low = n_.lower()
    if any(k in low for k in ("victory", "scarlett", "d3d12", "ig", "intel")):
        print("  0x%012x 0x%-8x %s" % (b, s, n_))
