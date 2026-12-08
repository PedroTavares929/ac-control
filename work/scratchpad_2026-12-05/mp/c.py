# usage: c.py N x0 y0 x1 y1 outname [scale] [rot] [mode]
import sys
from PIL import Image, ImageOps
P="/home/server/Desktop/ac-control/fotos/01_placas/"
idx={}
for l in open("/home/server/Desktop/ac-control/analysis/photo_index.txt"):
    p=l.split()
    if len(p)==2: idx[int(p[0])]=p[1]
n=int(sys.argv[1]); x0,y0,x1,y1=map(int,sys.argv[2:6]); out=sys.argv[6]
sc=float(sys.argv[7]) if len(sys.argv)>7 else 1
rot=int(sys.argv[8]) if len(sys.argv)>8 else 0
mode=sys.argv[9] if len(sys.argv)>9 else ""
im=ImageOps.exif_transpose(Image.open(P+idx[n]))
c=im.crop((x0,y0,x1,y1))
if sc!=1: c=c.resize((int(c.width*sc),int(c.height*sc)),Image.LANCZOS)
if rot: c=c.rotate(rot,expand=True)
if "g" in mode: c=ImageOps.grayscale(c)
if "a" in mode: c=ImageOps.autocontrast(c,cutoff=1)
if "e" in mode: c=ImageOps.equalize(c)
path=out if out.startswith("/") else "/home/server/Desktop/ac-control/analysis/crops/main_power/"+out
c.save(path,quality=92)
print(path,c.size)
