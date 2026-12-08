import cv2, numpy as np, glob
from PIL import Image, ImageOps
d='/home/server/Desktop/ac-control/fotos/01_placas/'
ids=['122622943','122623972','122624690','122625569','122626844','122627769','122628840','122630453','122631545','122632457','122633425','122634301','122635147']
ims=[]
for i in ids:
    im=ImageOps.exif_transpose(Image.open(d+'PXL_20261205_%s.MACRO_FOCUS.jpg'%i)).convert('RGB')
    im=im.resize((im.width//4,im.height//4))
    ims.append(cv2.cvtColor(np.array(im),cv2.COLOR_RGB2BGR))
st=cv2.Stitcher_create(cv2.Stitcher_SCANS)
st.setPanoConfidenceThresh(0.3)
s,pano=st.stitch(ims)
print('status',s)
if s==0:
    cv2.imwrite('/tmp/claude-1000/s/111267793269/scratchpad/pano.jpg',pano); print(pano.shape)
