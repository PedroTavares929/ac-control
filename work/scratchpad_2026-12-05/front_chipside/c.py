import sys
from PIL import Image, ImageOps, ImageFilter
Image.MAX_IMAGE_PIXELS=None
P='/home/server/Desktop/ac-control/fotos/01_placas/'
names={'01':'PXL_20261205_121924071.MACRO_FOCUS.jpg','02':'PXL_20261205_121928002.MACRO_FOCUS.MP.jpg','03':'PXL_20261205_121928848.MACRO_FOCUS.jpg','17':'PXL_20261205_122655480.MACRO_FOCUS.MP.jpg','18':'PXL_20261205_122700759.MACRO_FOCUS.MP.jpg','19':'PXL_20261205_122705856.MACRO_FOCUS.MP.jpg','20':'PXL_20261205_122709485.MACRO_FOCUS.MP.jpg','E1':'../fotos/02_placa_frontal/PXL_20261205_125007542.jpg','E2':'../fotos/02_placa_frontal/PXL_20261205_125015987.MACRO_FOCUS.jpg'}
a=sys.argv
im=ImageOps.exif_transpose(Image.open(P+names[a[1]]))
out=a[2]
x0,y0,x1,y1=map(int,a[3:7]); x1=min(x1,im.width); y1=min(y1,im.height)
c=im.crop((x0,y0,x1,y1))
s=float(a[7]) if len(a)>7 else 1
r=float(a[8]) if len(a)>8 else 0
e=a[9] if len(a)>9 else ''
if r: c=c.rotate(r,expand=True,resample=Image.BICUBIC)
if s!=1: c=c.resize((int(c.width*s),int(c.height*s)),Image.LANCZOS)
if 'g' in e: c=ImageOps.grayscale(c)
if 'a' in e: c=ImageOps.autocontrast(c,cutoff=1)
if 'u' in e: c=c.filter(ImageFilter.UnsharpMask(2,150,3))
if 'i' in e: c=ImageOps.invert(c.convert('RGB'))
if not out.startswith('/'): out='/home/server/Desktop/ac-control/analysis/crops/front_chipside/'+out
c.save(out,quality=92); print(out,c.size)
