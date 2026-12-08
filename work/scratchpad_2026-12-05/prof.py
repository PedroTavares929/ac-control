import sys, colorsys, numpy as np
from PIL import Image, ImageOps
d='/home/server/Desktop/ac-control/fotos/01_placas/'
ids={4:'122622943',5:'122623972',6:'122624690',7:'122625569',8:'122626844',9:'122627769',10:'122628840',11:'122630453',12:'122631545',13:'122632457',14:'122633425',15:'122634301',16:'122635147'}
p=int(sys.argv[1]); x0,x1,y0,y1=map(int,sys.argv[2:6]); step=int(sys.argv[6]) if len(sys.argv)>6 else 4
a=np.asarray(ImageOps.exif_transpose(Image.open(d+'PXL_20261205_%s.MACRO_FOCUS.jpg'%ids[p])).convert('RGB')).astype(float)
for x in range(x0,x1,step):
    c=np.median(a[y0:y1,x:x+step].reshape(-1,3),axis=0)
    h,s,v=colorsys.rgb_to_hsv(*(c/255))
    print(x, '%3d %3d %3d'%tuple(c), 'h=%3d s=%.2f v=%.2f'%(h*360,s,v), '#'*int(v*30))
