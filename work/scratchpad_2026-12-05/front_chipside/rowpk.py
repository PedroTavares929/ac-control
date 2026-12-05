import sys, numpy as np
from PIL import Image
im=np.asarray(Image.open(sys.argv[1]).convert('L'),dtype=float)
xa,xb=map(int,sys.argv[3].split(','))
for y in map(int,sys.argv[2].split(',')):
    p=im[y-4:y+5,xa:xb].mean(0)
    k=np.ones(5)/5; p=np.convolve(p,k,'same')
    thr=(np.percentile(p,90)+np.percentile(p,10))/2
    a=p>thr; starts=np.where(a[1:]&~a[:-1])[0]+1+xa
    print(y,len(starts),list(starts))
