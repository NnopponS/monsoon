"""Hand-authored material recipes. All marks are original; no downloaded textures."""
from pathlib import Path
from PIL import Image, ImageDraw
from math import *
import random
N=256; PAD=8
# Eight plates. Each is seamlessly tiled and inset in a mirrored wrap gutter.
im=Image.new('RGB',(4*(N+PAD*2),2*(N+PAD*2)))
for layer in range(8):
    r=random.Random(90271+layer)
    # Large and fine tonal structure never changes the gameplay-driven base hue.
    tiny=Image.new('L',(16,16));tiny.putdata([r.randrange(0,37) for _ in range(256)])
    tiny=tiny.resize((256,256),Image.Resampling.BICUBIC)
    detail=Image.new('RGB',(N,N)); px=detail.load()
    for y in range(N):
        for x in range(N):
            n=max(0,min(254,202+tiny.getpixel((x,y))//2+r.randrange(0,21)))
            px[x,y]=(n,min(255,n+1),min(255,n+1))
    d=ImageDraw.Draw(detail)
    def tone(v):return (v,v,v)
    def lines(points,color,width=1):
        for dx in (-256,0,256):
            for dy in (-256,0,256):
                d.line([(round(x+dx),round(y+dy)) for x,y in points],fill=tone(color),width=width)
    if layer==0: # chalky plaster with damp inclusions
        for _ in range(300):
            x,y=r.randrange(N),r.randrange(N); ll=r.randrange(2,10)
            lines([(x,y),(x+2,y-1),(x+ll,y)],r.randrange(184,227))
    if layer==1: # irregular weathered teak planks, growth lines, knots and paired nail heads
        for j in range(4):
            y=j*64;lines([(0,y),(255,y)],115,3);lines([(0,y+2),(255,y+2)],239)
            end=(93+j*41)%256;lines([(end,y+3),(end-1,y+60)],147,2)
            for yy in (y+10,y+54):
                for xx in (end-6,end+6):d.ellipse((xx-1,yy-1,xx+1,yy+1),fill=tone(122))
            knotx=(38+89*j)%256;knoty=y+33
            for k in (3,7,12):
                d.arc((knotx-k*1.7,knoty-k*.46,knotx+k*1.7,knoty+k*.46),4,350,fill=tone(160+k),width=1)
            for yy in range(y+6,y+62,4):
                phase=r.uniform(-3,3);start=r.randint(0,217);length=r.randint(30,126)
                lines([(x,yy+sin(x*.07+phase)*1.1+3*exp(-((x-knotx)/20)**2)*sin((yy-y)/14)) for x in range(start,start+length,3)],r.randrange(168,210))
    if layer==2: # each roof tile has a hanging nose, overlap shadow and raised channel
        d.rectangle((0,0,256,256),fill=tone(148))
        for row in range(-1,9):
            y=row*32
            for j in range(-1,10):
                x=j*32+(row%2)*16
                g=r.randint(198,234)
                pts=[(x,y),(x+31,y),(x+31,y+21),(x+26,y+29),(x+16,y+32),(x+6,y+29),(x,y+22)]
                d.polygon(pts,fill=tone(g))
                d.line(pts[2:]+[pts[0]],fill=tone(122),width=2)
                d.line([(x+2,y+2),(x+2,y+20),(x+7,y+26)],fill=tone(250),width=2)
                d.line([(x+6,y+4),(x+6,y+19)],fill=tone(231));d.line([(x+27,y+3),(x+27,y+18),(x+23,y+24)],fill=tone(177))
    if layer==3: # gravel bound in wet tar; spare restrained cracks with bright wet rims
        for _ in range(2100):
            x,y=r.randrange(N),r.randrange(N);sz=r.choice([1,1,1,2,2,3]);v=r.randrange(165,250)
            d.line(((x,y),(x+sz,y)),fill=tone(v))
        for j in range(3):
            x,y=r.randrange(N),r.randrange(N);pts=[(x,y)]
            for k in range(8):x+=r.randrange(4,12);y+=r.randrange(-5,5);pts.append((x,y))
            lines(pts,149);lines([(x,y+1) for x,y in pts],239)
    if layer==4: # wind-driven water, ripple lines break around the two crossing waves
        for _ in range(240):
            x,y=r.randrange(N),r.randrange(N);ll=r.randrange(3,24)
            lines([(x,y),(x+ll*.4,y+1),(x+ll,y-.2)],r.randrange(190,247))
        for cx,cy,stretch in [(70,83,1),(189,187,.7)]:
            for k in range(5):
                k=k+1;pts=[(cx+cos(t*.055)*k*8*stretch,cy+sin(t*.055)*k*2.8) for t in range(6,80)]
                lines(pts,236-k*3)
    if layer==5: # marsh turf: intermittent tufts and cut stubble, not a checker grid
        for _ in range(220):
            x,y=r.randrange(N),r.randrange(N);sz=r.randrange(2,8);v=r.randrange(177,214)
            lines([(x-sz,y-3),(x,y),(x+1,y-sz)],v);lines([(x+2,y),(x+sz,y-sz//2)],241)
    if layer==6: # leaf vein ladder
        for y in range(-64,300,18):
            lines([(0,y+45),(49,y+25),(128,y),(208,y+25),(256,y+48)],177,2)
            lines([(0,y+48),(52,y+28),(128,y+2),(205,y+27),(256,y+51)],234)
        lines([(129,0),(127,128),(129,256)],250,3)
    if layer==7: # brushed galvanized steel; spot fixings and dark folds
        for j in range(8):
            x=j*32;lines([(x,0),(x,256)],163,3);lines([(x+3,0),(x+3,256)],249,2)
            for y in (23,151):
                d.ellipse((x+6,y,x+9,y+3),fill=tone(137));d.point((x+7,y),fill=tone(250))
    cell=Image.new('RGB',(N+2*PAD,N+2*PAD))
    for offx in (-N,0,N):
        for offy in (-N,0,N):cell.paste(detail,(PAD+offx,PAD+offy))
    im.paste(cell,((layer%4)*cell.width,(layer//4)*cell.height))
im.save(Path(__file__).with_name('valley_surfaces.jpg'), quality=87, subsampling=0, optimize=True)
