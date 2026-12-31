from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
import math
ROOT=Path(__file__).resolve().parents[1]
def blend(a,b,t):return tuple(round(x+(y-x)*t) for x,y in zip(a,b))
def rgb(h):return tuple(bytes.fromhex(h))
im=Image.new("RGB",(1024,1024))
pix=im.load()
for y in range(1024):
    for x in range(1024):
        t=min(1,(x+y)/1650)
        pix[x,y]=blend(rgb("341C3E"),rgb("A54269"),t)
d=ImageDraw.Draw(im)
# Sculptural manicure trio: stylized tall polished nails, not hand photo.
def bezier(p):
 return [tuple(round(sum(math.comb(3,k)*(1-t)**(3-k)*t**k*p[k][j] for k in range(4))) for j in range(2)) for t in [i/100 for i in range(101)]]
def nail(cx,cy,w,h,base,accent):
    pts=bezier([(cx-w*.45,cy+h*.75),(cx-w*.58,cy+h*.41),(cx-w*.28,cy+h*.06),(cx,cy)])+bezier([(cx,cy),(cx+w*.28,cy+h*.06),(cx+w*.58,cy+h*.41),(cx+w*.45,cy+h*.75)])+bezier([(cx+w*.45,cy+h*.75),(cx+w*.35,cy+h*1.04),(cx-w*.35,cy+h*1.04),(cx-w*.45,cy+h*.75)])
    mask=Image.new("L",im.size);ImageDraw.Draw(mask).polygon(pts,fill=255)
    layer=Image.new("RGB",im.size);ld=ImageDraw.Draw(layer)
    c=rgb(base)
    for x in range(int(cx-w),int(cx+w)):
      v=max(0,1-abs(x-(cx-w*.28))/(w*.55))
      ld.line([(x,0),(x,1024)],fill=blend(c,(255,255,255),v*.29))
    im.paste(layer,mask=mask)
    a=Image.new("RGB",im.size,rgb(accent)); m=Image.new("L",im.size); md=ImageDraw.Draw(m)
    md.polygon([(cx-w,cy),(cx+w,cy),(cx+w,cy+h*.27),(cx,cy+h*.43),(cx-w,cy+h*.27)],fill=255)
    from PIL import ImageChops
    im.paste(a,mask=ImageChops.multiply(mask,m))
nail(325,340,175,390,"EAB8BB","F7D6CC")
nail(515,205,192,525,"F4D6CC","C16686")
nail(706,340,175,390,"D5769D","F5D6CA")
d=ImageDraw.Draw(im)
def star(cx,cy,r):
 d.polygon([(cx,cy-r),(cx+r*.22,cy-r*.22),(cx+r,cy),(cx+r*.22,cy+r*.22),(cx,cy+r),(cx-r*.22,cy+r*.22),(cx-r,cy),(cx-r*.22,cy-r*.22)],fill="white")
star(765,226,56);star(240,260,32)
im.save(ROOT/"Assets.xcassets/AppIcon.appiconset/AppIcon.png")
im.resize((320,320),Image.Resampling.LANCZOS).save(ROOT/"Docs/icon-preview.png")
