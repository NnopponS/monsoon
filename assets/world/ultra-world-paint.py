"""Monsoon 2004 field plates: authored material masks, not borrowed photos.

Rebuild with Python 3, NumPy, SciPy and Pillow. Pack R = tonal mark,
G = surface roughness, B = micro-relief height. Godot samples as linear data.
"""
from pathlib import Path
import math
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw

S=384
PAD=12
C=S+2*PAD
Y,X=np.mgrid[:S,:S].astype(np.float32)
out=Image.new("RGB",(C*4,C*2))

def periodic(rng, sigma, span=1.0):
    g=gaussian_filter(rng.normal(size=(S,S)).astype(np.float32),sigma,mode="wrap")
    return np.tanh(g/max(.00001,g.std())*.63)*span

def drawn(fn):
    plate=Image.new("L",(S,S))
    fn(ImageDraw.Draw(plate))
    return np.asarray(plate).astype(np.float32)/255.0

def stroke(d,pts,color=255,width=1):
    for ox in (-S,0,S):
        for oy in (-S,0,S):
            d.line([(round(x+ox),round(y+oy)) for x,y in pts],fill=color,width=width,joint="curve")

for i in range(8):
    rng=np.random.default_rng(775611+i*13)
    block=periodic(rng,32)
    brush=periodic(rng,8)
    spread=periodic(rng,3.7)
    dust=periodic(rng,.88)
    grit=periodic(rng,.45)
    stain=np.clip((block+brush*.21)*1.5-.35,0,1)
    tone=.66+block*.09+brush*.028+dust*.025
    rough=np.ones_like(tone)*.76+dust*.055
    high=.49+brush*.083+spread*.095+dust*.047
    if i==0: # Lime plaster. Stippled peeling paint and smooth repairs over damp patches.
        dabs=np.clip((spread+brush*.70+block*.20)*1.31-.41,0,1)
        flake=np.clip((dust+spread*.52-.65)*1.37,0,1)
        def crazing(draw):
            for k in range(10):
                x,y=rng.uniform(0,S,2)
                walk=[(x,y)]
                for j in range(4):
                    x+=rng.uniform(3,12)
                    y+=rng.uniform(-4,4)
                    walk.append((x,y))
                stroke(draw,walk,140,1)
        crack=drawn(crazing)
        tone+=dabs*.13-flake*.122-stain*.20-crack*.15
        rough=.68+spread*.15-flake*.08+dabs*.13
        high+=dabs*.18-flake*.061-crack*.09
    elif i==1: # Teak. Broken-end seams, cup-shaped checks, growth domes, nail pairs.
        yrow=np.mod(Y,96)
        row=np.floor(Y/96).astype(np.int32)
        splits=np.array([113,246,49,176],dtype=np.float32)[row]
        along=np.tanh(gaussian_filter(rng.normal(size=(S,S)),sigma=(.8,20),mode="wrap")*11)
        stripe=np.sin((Y+periodic(rng,12)*3.8+along*.51)*math.tau/8.0)
        rim=np.exp(-((yrow-2.5)/1.8)**2)
        sea=np.exp(-((yrow-.3)/1.2)**2)
        cut=np.exp(-((X-splits-along*.7)/1.4)**2)*np.clip(yrow*.16,0,1)
        def nailing(draw):
            for jj in range(4):
                z=jj*96
                x=float([113,246,49,176][jj])
                for dx in [-8,9]:
                    for py in [z+12,z+81]:
                        px=x+dx
                        draw.ellipse((px-2,py-2,px+2,py+2),fill=212)
                x=float([51,173,299,84][jj]);y=z+42
                for k in range(3,20,2):
                    draw.arc((x-k*2.1,y-k*.44,x+k*2.1,y+k*.44),14,358,fill=125,width=1)
        knots=drawn(nailing)
        tone=.65+along*.14+stripe*.055+block*.116+rim*.15-sea*.45-cut*.32-knots*.28-dust*.037
        rough=.59+along*.09+stain*.11+sea*.28+cut*.19
        high=.53+rim*.187-sea*.27-cut*.21+along*.06+stripe*.048-knots*.113
    elif i==2: # Overlapped terracotta. Convex sections with worn crown and chipped joints.
        row=np.floor(Y/48)
        u=np.mod(X+24*(row%2),48)/48
        v=np.mod(Y,48)/48
        arc=np.sin(math.pi*u)
        lip=.82+.17*arc
        below=np.clip((v-lip+.03)*13,0,1)
        high=.24+.40*arc-.18*below+.035*dust
        tone=.54+.205*arc-.24*below+.046*block+.041*grit+np.exp(-((u-.22)/.075)**2)*.033
        rough=.77-dust*.034+below*.13+.03*block
    elif i==3: # Bound river gravel. Polished wet pebble tops break up drier grooves.
        def gravel(draw):
            for j in range(2500):
                a,b=rng.uniform(0,S,2)
                rr=rng.uniform(.52,3.8) if j%6==0 else rng.uniform(.45,1.57)
                v=int(rng.integers(130,245))
                draw.ellipse((a-rr,b-rr*.69,a+rr,b+rr*.69),fill=v)
        aggregate=drawn(gravel)
        def roadseams(draw):
            for j in range(4):
                x,y=rng.uniform(0,S,2)
                walk=[(x,y)]
                for k in range(9):
                    x+=rng.uniform(3,12)
                    y+=rng.uniform(-6,7)
                    walk.append((x,y))
                stroke(draw,walk,180 if j%2==0 else 112,j%2+1)
        crack=drawn(roadseams)
        slick=np.clip((block+brush*.35)*.75+.34,0,.97)
        tone=.54+block*.122+aggregate*.205-dust*.049-crack*.19-slick*.074
        rough=.72-slick*.34+aggregate*.13+dust*.026
        high=.44+aggregate*.24+spread*.071-crack*.18
    elif i==4: # Quiet irrigation water underneath the animated gameplay surface.
        fan=np.sin(Y*math.tau/21+block*6.0+np.sin(X*math.tau/181)*1.7)
        tone=.65+.077*fan+.084*brush+.03*dust
        rough=.27+.065*fan
        high=.49+.082*fan+.058*spread
    elif i==5: # Paddy silt. Sporadic blade and cut stubble, between slick pockets.
        def blades(draw):
            for j in range(322):
                a,b=rng.uniform(0,S,2)
                stem=rng.uniform(2,11)
                sgn=rng.choice([-1,1])
                stroke(draw,[(a,b),(a+sgn*stem*.27,b-stem*.63),(a+sgn*stem*.66,b-stem)],int(rng.integers(60,240)),int(rng.integers(1,3)))
        stubble=drawn(blades)
        tone=.58+block*.17+brush*.14+stubble*.177+grit*.072
        rough=.73+brush*.17+stubble*.040
        high=.46+stubble*.33+spread*.084+dust*.045
    elif i==6: # Palm leaf cuticle. Fine branching venation, central midrib and water marks.
        fan=np.exp(-np.abs(np.sin((Y+np.abs(X-192)*.48)*math.tau/22))*15)
        rib=np.exp(-((X-192-periodic(rng,11)*2)/5.7)**2)
        tone=.65+fan*.09+rib*.22+brush*.106- stain*.13
        rough=.53+spread*.137+fan*.07-rib*.13
        high=.42+fan*.15+rib*.23+dust*.046
    else: # Galvanized tin. Crimp seams, abraded ridges, zinc flowers and oxidized speckling.
        u=np.mod(X,48)/48
        crimp=np.exp(-((u-.096)/.036)**2)
        valley=np.exp(-((u-.02)/.027)**2)
        spangle=np.cos(spread*9+brush*13)*(.035+.054*abs(brush))
        pitting=np.clip((grit+brush*.66-.48)*1.71,0,1)
        tone=.61+crimp*.25-valley*.24+spangle-pitting*.15
        rough=.46+brush*.18+pitting*.27
        high=.48+crimp*.26-valley*.19+dust*.065
    tile=Image.fromarray(np.uint8(np.clip(np.stack([tone,rough,high],axis=2),.01,.98)*255))
    cell=Image.new("RGB",(C,C))
    for x in (-S,0,S):
        for y in (-S,0,S):
            cell.paste(tile,(PAD+x,PAD+y))
    out.paste(cell,(i%4*C,i//4*C))
out.save(Path(__file__).with_name("ultra-world-surface.webp"),format="WEBP",lossless=True,quality=84,method=6)
