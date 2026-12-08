from PIL import Image, ImageOps, ImageDraw
im=ImageOps.exif_transpose(Image.open('/home/server/Desktop/ac-control/fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg')).convert('RGB')
im=im.crop((340,780,3580,2280))
d=ImageDraw.Draw(im)
SW=[(794,1037),(1380,1083),(1380,1380),(669,1709),(919,1709),(1383,1680),(1387,2080),(1840,1701),(2533,1080),(2533,1380),(2536,1673),(2543,2073),(3097,1030),(2989,1694),(3229,1694),(2090,1701)]
LED=[(566,994),(704,1059),(894,1059),(1257,990),(1479,1080),(1261,1297),(1483,1377),(1266,1583),(1483,1673),(576,1716),(1026,1716),(1269,2037),(1487,2073),(1747,1701),
(2653,997),(2436,1083),(3003,1059),(3186,1056),(3317,990),(2654,1294),(2440,1376),(2657,1576),(2443,1666),(2886,1694),(3317,1697),(2446,2061),(2661,2016),(2186,1701)]
P4=[(619,1394),(804,1394),(983,1394),(1790,1391),(1961,1391),(2129,1391),(2926,1387),(3093,1387),(3264,1387)]
def mk(lst,col,pre,r):
    for i,(x,y) in enumerate(lst,1):
        x-=340;y-=780
        d.ellipse([x-r,y-r,x+r,y+r],outline=col,width=6)
        d.text((x+r,y-r-30),pre+str(i),fill=col,font_size=40)
mk(SW,(255,0,255),'S',55); mk(LED,(0,200,255),'L',35); mk(P4,(255,255,0),'B',40)
im.save('/home/server/Desktop/ac-control/analysis/crops/front_buttonside/e3_count_annotated.jpg',quality=88)
t=im.copy(); t.thumbnail((1900,1900)); t.save('/tmp/claude-1000/s/111267793269/scratchpad/annot_s.jpg')
print(len(SW),len(LED),len(P4))
