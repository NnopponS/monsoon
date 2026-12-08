"""Original deterministic pigment, aggregate and corrosion atlas (no source images)."""
import numpy as np
from PIL import Image, ImageFilter
from pathlib import Path
ASSET_DIR=Path(__file__).resolve().parents[2]/'assets'/'pump'
rng=np.random.default_rng(2004);n=384; y,x=np.indices((n,n)); atlas=[]
def noise(s):
 a=rng.random((s,s));xx=x*s/n;yy=y*s/n;i=xx.astype(int);j=yy.astype(int);u=xx-i;v=yy-j;u=u*u*(3-2*u);v=v*v*(3-2*v)
 return (a[j%s,i%s]*(1-u)+a[j%s,(i+1)%s]*u)*(1-v)+(a[(j+1)%s,i%s]*(1-u)+a[(j+1)%s,(i+1)%s]*u)*v
for k in range(4):
 co,mid,fine=noise(6),noise(27),noise(91);grit=rng.normal(0,1,(n,n))
 lum=((co-.5)*37+(mid-.5)*22+(fine-.5)*9+grit*4)
 if k==0: # chloride tide blooming, poured concrete forms, pockmarks
  b=np.array([173,166,146]); lum-=12*((x%193<2)|(y%191<2))
  lum+=12*np.sin((y/n)*6.28+(co-.5)*3)*(1-co)
  pits=(fine<.17)&(mid>.45);lum-=21*pits
 elif k==1: # worn mint enamel, pitted salt and weld passes
  b=np.array([113,151,132]);scr=(mid>.74)&(fine>.56)
  lum-=27*scr;lum+=(fine-.5)*11
 elif k==2: # brown iron, directional scratches
  b=np.array([161,130,94]);lum+=np.sin(y*2.5+.6*np.sin(x*.08))*2;lum-=(mid>.76)*16
 else: # moist poured floor, seams on staggered little pavers
  b=np.array([132,145,139]); ix=(x+(y//48%2)*32)%96;iy=y%48
  lum-=27*((ix<=2)|(iy<=2));lum+=9*((ix==3)|(iy==3));lum+=(grit>1.8)*13
 rgb=lum[:,:,None]+b[None,None,:];rgb[:,:,0]+=np.maximum(0,mid-.65)*82;rgb[:,:,2]-=np.maximum(0,co-.60)*47
 atlas.append(Image.fromarray(np.uint8(np.clip(rgb,0,255))))
for i,name in enumerate(['salt_concrete','flaked_jade','oxide_iron','floor_units']):
 atlas[i].save(ASSET_DIR/(name+'.jpg'),quality=80,optimize=True)
