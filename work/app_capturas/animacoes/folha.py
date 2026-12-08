import cv2, glob, sys, os, numpy as np
pasta, prefixo, saida = sys.argv[1], sys.argv[2], sys.argv[3]
y0, y1 = (int(sys.argv[4]), int(sys.argv[5])) if len(sys.argv) > 5 else (0, None)
fs = sorted(glob.glob(f'{pasta}/{prefixo}_*.png'))
ims = []
for f in fs:

    ms = os.path.basename(f)[len(prefixo)+1:-4]
    if not ms.isdigit(): continue
    im = cv2.imread(f)[y0:y1]
    cv2.putText(im, f'{int(ms)} ms', (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.9, (0, 255, 255), 2)
    ims.append(im)
w = min(5, len(ims))
while len(ims) % w: ims.append(np.zeros_like(ims[0]))
linhas = [np.hstack(ims[i:i+w]) for i in range(0, len(ims), w)]
cv2.imwrite(saida, np.vstack(linhas))
print(saida, np.vstack(linhas).shape)
