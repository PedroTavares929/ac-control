import sys
from PIL import Image, ImageOps
d='/home/server/Desktop/ac-control/fotos/01_placas/'
ids={4:'122622943',5:'122623972',6:'122624690',7:'122625569',8:'122626844',9:'122627769',10:'122628840',11:'122630453',12:'122631545',13:'122632457',14:'122633425',15:'122634301',16:'122635147'}
out='/home/server/Desktop/ac-control/analysis/crops/front_buttonside/'
# usage: crop.py photo x0 y0 x1 y1 scale rot name [ac]
p=int(sys.argv[1]); x0,y0,x1,y1=map(int,sys.argv[2:6]); sc=float(sys.argv[6]); rot=int(sys.argv[7]); name=sys.argv[8]
ac=len(sys.argv)>9
im=ImageOps.exif_transpose(Image.open(d+'PXL_20261205_%s.MACRO_FOCUS.jpg'%ids[p])).convert('RGB')
c=im.crop((x0,y0,x1,y1))
if rot: c=c.rotate(rot,expand=True)
if sc!=1: c=c.resize((int(c.width*sc),int(c.height*sc)),Image.LANCZOS)
if ac: c=ImageOps.autocontrast(c,cutoff=1)
c.save(out+name,quality=92)
print(out+name,c.size)
