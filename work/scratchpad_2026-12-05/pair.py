import cv2, numpy as np
from PIL import Image, ImageOps
d='/home/server/Desktop/ac-control/fotos/01_placas/'
ids=['122622943','122623972','122624690','122625569','122626844','122627769','122628840','122630453','122631545','122632457','122633425','122634301','122635147']
S=4
ims=[]
for i in ids:
    im=ImageOps.exif_transpose(Image.open(d+'PXL_20261205_%s.MACRO_FOCUS.jpg'%i)).convert('RGB')
    im=im.resize((im.width//S,im.height//S))
    ims.append(np.array(im))
sift=cv2.SIFT_create(4000)
kd=[sift.detectAndCompute(cv2.cvtColor(a,cv2.COLOR_RGB2GRAY),None) for a in ims]
bf=cv2.BFMatcher()
import itertools
res={}
for a,b in itertools.combinations(range(13),2):
    m=bf.knnMatch(kd[a][1],kd[b][1],k=2)
    good=[x for x,y in m if x.distance<0.7*y.distance]
    if len(good)<15: continue
    pa=np.float32([kd[a][0][g.queryIdx].pt for g in good]); pb=np.float32([kd[b][0][g.trainIdx].pt for g in good])
    M,inl=cv2.estimateAffinePartial2D(pb,pa,ransacReprojThreshold=4)
    if M is None: continue
    n=int(inl.sum())
    if n<20: continue
    ang=np.degrees(np.arctan2(M[1,0],M[0,0])); sc=np.hypot(M[0,0],M[1,0])
    print('#%02d<-#%02d inl=%d tx=%.0f ty=%.0f rot=%.1f sc=%.2f'%(a+4,b+4,n,M[0,2]*S,M[1,2]*S,ang,sc))
    res[(a,b)]=M
np.save('/tmp/claude-1000/s/111267793269/scratchpad/pairs.npy',res,allow_pickle=True)
