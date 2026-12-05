import sys, numpy as np
from PIL import Image, ImageOps
Image.MAX_IMAGE_PIXELS=None
exec(open('/tmp/claude-1000/s/111267793269/scratchpad/front_chipside/names.py').read())
ph=sys.argv[1]; x0,y0,x1,y1=map(float,sys.argv[2:6]); offs=[float(v) for v in sys.argv[6].split(',')]
im=np.asarray(ImageOps.exif_transpose(Image.open(P+names[ph])).convert('L'),dtype=float)
from scipy.ndimage import map_coordinates, gaussian_filter1d
L=int(np.hypot(x1-x0,y1-y0)); t=np.linspace(0,1,L)
nx,ny=-(y1-y0)/L,(x1-x0)/L
for o in offs:
    xs=x0+(x1-x0)*t+nx*o; ys=y0+(y1-y0)*t+ny*o
    p=map_coordinates(im,[ys,xs],order=1); p=gaussian_filter1d(p,1.5)
    thr=(p.max()+p.min())/2
    above=p>thr; edges=np.sum(above[1:]&~above[:-1])
    from scipy.signal import find_peaks
    pk,_=find_peaks(p,prominence=(p.max()-p.min())*0.25,distance=5)
    print(o,'crossings',edges,'peaks',len(pk),'spacing',np.round(np.diff(pk).mean(),1) if len(pk)>1 else 0, list(pk))
