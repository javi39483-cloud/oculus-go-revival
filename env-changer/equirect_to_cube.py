from PIL import Image
import math
import os
import sys

src = sys.argv[1]
outdir = sys.argv[2]
FACE = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
os.makedirs(outdir, exist_ok=True)

im = Image.open(src).convert("RGB")
W, H = im.size
p = im.load()

faces = ["px", "nx", "py", "ny", "pz", "nz"]


def dir_for(face, s, t):
    u = 2 * s - 1
    v = 2 * t - 1
    if face == "px":
        return (1, -v, -u)
    if face == "nx":
        return (-1, -v, u)
    if face == "py":
        return (u, 1, v)
    if face == "ny":
        return (u, -1, -v)
    if face == "pz":
        return (u, -v, 1)
    return (-u, -v, -1)


for face in faces:
    out = Image.new("RGB", (FACE, FACE))
    op = out.load()
    for j in range(FACE):
        t = (j + 0.5) / FACE
        for i in range(FACE):
            s = (i + 0.5) / FACE
            x, y, z = dir_for(face, s, t)
            l = math.sqrt(x * x + y * y + z * z)
            x, y, z = x / l, y / l, z / l
            lon = math.atan2(x, z)
            lat = math.asin(y)
            si = int(((lon / (2 * math.pi)) + 0.5) * W) % W
            ti = max(0, min(H - 1, int((0.5 - lat / math.pi) * H)))
            op[i, j] = p[si, ti]
    out.save(os.path.join(outdir, face + ".png"))
    print("face", face, "ok")
