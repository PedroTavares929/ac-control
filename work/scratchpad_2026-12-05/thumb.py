import sys
from PIL import Image, ImageOps
P="/home/server/Desktop/ac-control/fotos/01_placas/"
idx={}
for l in open("/home/server/Desktop/ac-control/analysis/photo_index.txt"):
    p=l.split()
    if len(p)==2: idx[int(p[0])]=p[1]
for n in map(int,sys.argv[1:]):
    im=ImageOps.exif_transpose(Image.open(P+idx[n]))
    t=im.copy(); t.thumbnail((1400,1400))
    t.save(f"/tmp/claude-1000/s/111267793269/scratchpad/t{n}.jpg",quality=85); print(n,im.size)
