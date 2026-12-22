import struct
import sys

faces = ["px", "nx", "py", "ny", "pz", "nz"]
base = sys.argv[1] if len(sys.argv) > 1 else r"C:\Users\Compras Publicas\oculus-go-rebuild\envchanger\faces"
out_path = sys.argv[2] if len(sys.argv) > 2 else r"C:\Users\Compras Publicas\oculus-go-rebuild\envchanger\cube.ktx"
datas = []
for n in faces:
    b = open(base + "\\" + n + ".astc", "rb").read()
    assert b[:4] == bytes([0x13, 0xAB, 0xA1, 0x5C]), (n, b[:4])
    datas.append(b[16:])
assert len(set(len(d) for d in datas)) == 1
face_size = len(datas[0])

out = bytearray()
out += bytes.fromhex("ab4b5458203131bb0d0a1a0a")
out += struct.pack("<13I", 0x04030201, 0, 1, 0, 0x93B4, 0x1908, 1024, 1024, 0, 0, 6, 1, 32)
kv = b"KTXOrientation\x00S=r,T=d,R=i\x00"
out += struct.pack("<I", len(kv)) + kv + b"\x00" * ((4 - len(kv) % 4) % 4)
out += struct.pack("<I", face_size)
for d in datas:
    out += d

open(out_path, "wb").write(out)
print("KTX escrito:", out_path, len(out), "bytes")
