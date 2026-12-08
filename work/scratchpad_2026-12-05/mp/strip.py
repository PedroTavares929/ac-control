import sys
from PIL import Image, ImageOps, ImageDraw
P="/home/server/Desktop/ac-control/fotos/01_placas/"
idx={}
for l in open("/home/server/Desktop/ac-control/analysis/photo_index.txt"):
    p=l.split()
    if len(p)==2: idx[int(p[0])]=p[1]
n=int(sys.argv[1]); x0,y0,x1,y1=map(int,sys.argv[2:6]); out=sys.argv[6]; ticks=[int(t) for t in sys.argv[7].split(',')]
im=ImageOps.exif_transpose(Image.open(P+idx[n])).crop((x0,y0,x1,y1))
im=ImageOps.autocontrast(ImageOps.grayscale(im),cutoff=1).convert("RGB")
d=ImageDraw.Draw(im)
for i,t in enumerate(ticks):
    d.line([(t-x0,0),(t-x0,25)],fill=(255,0,0),width=3); d.text((t-x0-5,28),str(i+1),fill=(255,0,0))
im.save("/home/server/Desktop/ac-control/analysis/crops/main_power/"+out,quality=92); print(im.size)
