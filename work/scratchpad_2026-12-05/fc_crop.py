import sys
from PIL import Image, ImageOps
P="/home/server/Desktop/ac-control/fotos/01_placas/"
idx={l.split()[0]:l.split()[1] for l in open("/home/server/Desktop/ac-control/analysis/photo_index.txt") if l.strip()}
OUT="/home/server/Desktop/ac-control/analysis/crops/main_mcu_bottom/"
# usage: crop.py num name x0 y0 x1 y1 [scale] [rot] [ac]
n=sys.argv[1]; name=sys.argv[2]
im=ImageOps.exif_transpose(Image.open(P+idx[n]))
if name=="overview":
    im=im.copy(); im.thumbnail((1600,1600)); im.save(f"/tmp/claude-1000/s/111267793269/scratchpad/ov_{n}.jpg",quality=85); print(im.size, "full", ImageOps.exif_transpose(Image.open(P+idx[n])).size); sys.exit()
x0,y0,x1,y1=map(int,sys.argv[3:7])
sc=float(sys.argv[7]) if len(sys.argv)>7 else 1
rot=int(sys.argv[8]) if len(sys.argv)>8 else 0
ac=len(sys.argv)>9 and sys.argv[9]=="ac"
x1=min(x1,im.width);y1=min(y1,im.height)
c=im.crop((x0,y0,x1,y1))
if rot: c=c.rotate(rot,expand=True)
if sc!=1: c=c.resize((int(c.width*sc),int(c.height*sc)),Image.LANCZOS)
if ac: c=ImageOps.autocontrast(ImageOps.grayscale(c),cutoff=1)
fn=OUT+f"p{n}_{name}.jpg"; c.save(fn,quality=92); print(fn,c.size)
