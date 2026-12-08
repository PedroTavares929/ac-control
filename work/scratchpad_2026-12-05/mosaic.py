import cv2, numpy as np
from PIL import Image, ImageOps
d='/home/server/Desktop/ac-control/fotos/01_placas/'
ids=['122622943','122623972','122624690','122625569','122626844','122627769','122628840','122630453','122631545','122632457','122633425','122634301','122635147']
S=4
res=np.load('/tmp/claude-1000/s/111267793269/scratchpad/pairs.npy',allow_pickle=True).item()
H=[np.eye(3)]
for k in range(1,13):
    M=np.vstack([res[(k-1,k)],[0,0,1]])
    H.append(H[-1]@M)
ims=[]
for i in ids:
    im=ImageOps.exif_transpose(Image.open(d+'PXL_20261205_%s.MACRO_FOCUS.jpg'%i)).convert('RGB')
    ims.append(np.array(im.resize((im.width//S,im.height//S))))
h,w=ims[0].shape[:2]
pts=[]
for Hk in H:
    c=np.array([[0,0,1],[w,0,1],[0,h,1],[w,h,1]]).T
    pts.append((Hk@c)[:2].T)
pts=np.vstack(pts); mn=pts.min(0); mx=pts.max(0)
T=np.array([[1,0,-mn[0]],[0,1,-mn[1]],[0,0,1]])
W,Hh=int(mx[0]-mn[0])+1,int(mx[1]-mn[1])+1
canvas=np.zeros((Hh,W,3),np.uint8)
order=list(range(12,6,-1))+list(range(0,7))  # top row first then bottom row on top
for k in order:
    wa=cv2.warpAffine(ims[k],(T@H[k])[:2],(W,Hh))
    mask=cv2.warpAffine(np.ones((h,w),np.uint8)*255,(T@H[k])[:2],(W,Hh))
    canvas[mask>0]=wa[mask>0]
out=canvas.copy()
for k in range(13):
    c=(T@H[k]@np.array([w/2,h/2,1]))[:2]
    cv2.putText(out,'#%02d'%(k+4),(int(c[0])-40,int(c[1])),cv2.FONT_HERSHEY_SIMPLEX,1.5,(255,0,255),4)
cv2.imwrite('/tmp/claude-1000/s/111267793269/scratchpad/mosaic.jpg',cv2.cvtColor(canvas,cv2.COLOR_RGB2BGR))
cv2.imwrite('/tmp/claude-1000/s/111267793269/scratchpad/mosaic_lab.jpg',cv2.cvtColor(out,cv2.COLOR_RGB2BGR))
np.save('/tmp/claude-1000/s/111267793269/scratchpad/H.npy',np.array([T@Hk for Hk in H]))
print(W,Hh)
