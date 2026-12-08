import sys
from PIL import Image, ImageOps
import numpy as np
P="/home/server/Desktop/ac-control/fotos/01_placas/"
idx={}
for l in open("/home/server/Desktop/ac-control/analysis/photo_index.txt"):
    p=l.split()
    if len(p)==2: idx[int(p[0])]=p[1]
n=int(sys.argv[1]); x0,x1,y0,y1=map(int,sys.argv[2:6])
im=np.asarray(ImageOps.grayscale(ImageOps.exif_transpose(Image.open(P+idx[n])))).astype(float)
pr=im[y0:y1,x0:x1].mean(axis=0)
# smooth
k=int(sys.argv[6]) if len(sys.argv)>6 else 5
pr=np.convolve(pr,np.ones(k)/k,mode='same')
# find local minima (grooves between conductors) 
d=int(sys.argv[7]) if len(sys.argv)>7 else 15
mins=[i for i in range(d,len(pr)-d) if pr[i]==pr[i-d:i+d+1].min()]
maxs=[i for i in range(d,len(pr)-d) if pr[i]==pr[i-d:i+d+1].max()]
print("minima",len(mins),[x0+m for m in mins])
print("maxima",len(maxs),[x0+m for m in maxs])
