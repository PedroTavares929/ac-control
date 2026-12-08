import sys
from PIL import Image, ImageOps
im=ImageOps.exif_transpose(Image.open('/home/server/Desktop/ac-control/fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg')).convert('RGB')
out='/home/server/Desktop/ac-control/analysis/crops/front_buttonside/'
x0,y0,x1,y1=map(int,sys.argv[1:5]); sc=float(sys.argv[5]); rot=int(sys.argv[6]); name=sys.argv[7]; ac=len(sys.argv)>8
c=im.crop((x0,y0,x1,y1))
if rot: c=c.rotate(rot,expand=True)
if sc!=1: c=c.resize((int(c.width*sc),int(c.height*sc)),Image.LANCZOS)
if ac: c=ImageOps.autocontrast(c,cutoff=1)
c.save(out+name,quality=92); print(name,c.size)
