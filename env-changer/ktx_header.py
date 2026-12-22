import struct

p = r"C:\Users\Compras Publicas\oculus-go-rebuild\analysis\vrshell_apk\assets\basics95_curved_6x6_1024_linear.ktx"
b = open(p, "rb").read()
print("identifier:", b[:12].hex())
(endian, glType, glTypeSize, glFormat, glInternalFormat, glBaseInternalFormat,
 width, height, pixelDepth, numberOfArrayElements, numberOfFaces, numberOfMipmapLevels,
 bytesOfKeyValueData) = struct.unpack("<13I", b[12:64])
print(dict(endian=hex(endian), glType=glType, glTypeSize=glTypeSize, glFormat=glFormat,
           glInternalFormat=hex(glInternalFormat), glBaseInternalFormat=hex(glBaseInternalFormat),
           width=width, height=height, pixelDepth=pixelDepth, arr=numberOfArrayElements,
           faces=numberOfFaces, mips=numberOfMipmapLevels, kv=bytesOfKeyValueData))
off = 64
kv = b[off:off + bytesOfKeyValueData]
print("kv raw:", kv[:300])
off += bytesOfKeyValueData
for m in range(max(1, numberOfMipmapLevels)):
    imgSize = struct.unpack("<I", b[off:off + 4])[0]
    print("mip", m, "imageSize", imgSize)
    off += 4 + imgSize
print("fin offset", off, "de", len(b))
