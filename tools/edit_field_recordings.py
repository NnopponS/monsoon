"""Offline edits only: trims, EQ, level, fades and layers of field recordings."""
import subprocess, sys
from pathlib import Path
import numpy as np
from scipy.signal import butter,sosfilt
DEST=Path(__file__).resolve().parents[1]/'audio/field'
SRC=Path(sys.argv[1])
RATE=44100
DEST.mkdir(parents=True,exist_ok=True)
def read(k,n=1):
    f=SRC/('rain.ogg' if k=='rain' else k+'.recording.mp3')
    b=subprocess.check_output(['ffmpeg','-loglevel','error','-i',str(f),'-ar',str(RATE),'-ac',str(n),'-f','f32le','-'])
    return np.frombuffer(b,'<f4').reshape(-1,n).copy()
def eq(a,lo,hi):
    return sosfilt(butter(2,[lo,hi],fs=RATE,btype='bandpass',output='sos'),a,axis=0).astype('<f4')
def crop(a,t0,d):
    return a[int(t0*RATE):int((t0+d)*RATE)].copy()
def fade(a,h=.008,t=.075):
    q=min(len(a)//2,int(RATE*h));j=min(len(a)//2,int(RATE*t))
    if q:a[:q]*=np.linspace(0,1,q)[:,None]
    if j:a[-j:]*=np.linspace(1,0,j)[:,None]
    return a
def gain(a,p=.78):
    return a*(p/max(.00001,np.max(np.abs(a))))
def save(key,a):
    a=np.asarray(a,dtype='<f4')
    subprocess.run(['ffmpeg','-loglevel','error','-y','-ar',str(RATE),'-ac',str(a.shape[1]),'-f','f32le','-i','-','-c:a','libvorbis','-q:a','5',str(DEST/(key+'.ogg'))],input=a.tobytes(),check=True)
    print(f'{key}: {len(a)/RATE:.3f}s peak {max(np.abs(a).ravel()):.3f}')
def transient(a,n,d=.32):
    # Envelope peaks pick individual recorded footfalls/buttons, not synthetic grains.
    band=eq(a,110,5700)
    chunk=int(RATE*.025)
    x=np.sqrt(np.mean(band[:len(band)//chunk*chunk,0].reshape(-1,chunk)**2,axis=1))
    peaks=[]
    for k in np.argsort(x)[::-1]:
        when=k*chunk/RATE
        if when<.14 or when+d>len(a)/RATE or any(abs(when-i)<.46 for i in peaks):continue
        peaks.append(when)
        if len(peaks)==n:break
    assert len(peaks)==n,(len(a),peaks)
    return [fade(crop(a,i-.085,d),.010,min(.091,d/3)) for i in sorted(peaks)]
def loop(a,length,p):
    d=min(len(a),int(RATE*length));lead=min(int(RATE*.40),d//6)
    x=a[:d].copy();w=np.linspace(0,1,lead)[:,None]
    x[:lead]=x[-lead:]*(1-w)+x[:lead]*w
    return gain(x[:-lead],p)
def layer(*args):
    length=max(len(a)+int(t*RATE) for a,t,_ in args)
    dst=np.zeros((length,1),dtype='<f4')
    for a,t,k in args:
        z=int(RATE*t);dst[z:z+len(a)]+=a*k
    return fade(gain(dst,.74))
# Preserve real transients. A ten-second source loop used to place the SAME loud
# shower on every street. Cut between sheltered and open recorded perspectives.
rain=eq(read('rain',2),135,3750)
roof=eq(read('roof',2),125,3850)
canal=eq(read('canal',2),90,6300)
length=44
shower=loop(rain,9.8,.61)
indices=np.arange(round((length+.6)*RATE))
t=indices/RATE
# Irregular long lulls. The joining edit is at a quiet point of the shorter bed.
gust=np.interp(t,[0,5,12,19,25,31,38,length+.6],[.28,.59,.79,.31,.16,.34,.52,.28])
outdoors=shower[indices%len(shower)]*gust[:,None]
# Fine patter on a nearby roof remains audible when the downpour recedes.
outdoors+=crop(roof,10,length+.6)*.47
save('rain',loop(outdoors,length+.4,.61))
save('rain_eave',loop(crop(roof,15,37),37,.59))
# No rain overlay in the canal bed: leave space between wash and hull knocks.
save('canal',loop(crop(canal,13,41),41,.64))
if '--beds-only' in sys.argv:
    sys.exit(0)
canal=eq(read('canal',2),82,7500) # unchanged water used in the original spot foley below
for key,src in [('stone','gravel'),('wood','wood'),('mud','mud')]:
    for i,a in enumerate(transient(eq(read(src),90,8200),3,.29)):
        save(f'step_{key}{i}',gain(a,.60))
latch=transient(eq(read('cassette'),110,9300),7,.34)
motor=eq(read('motor'),105,6600)
metal=eq(read('metal'),105,8400)
thunder=eq(read('thunder'),98,4400)
water=fade(crop(canal.mean(axis=1,keepdims=True),3.4,.78))
for key,i in [('switch',0),('clue',1),('deny',3)]:
    save(key,gain(latch[i],.68))
save('cassette',layer((latch[2],0,.75),(fade(crop(motor,.72,1.32)),.15,.70)))
save('open',layer((latch[6],0,.61),(fade(crop(motor,2.2,.57)),.18,.72)))
save('reveal',layer((latch[5],0,.60),(fade(crop(motor,3.5,.8)),.14,.74)))
save('dash',gain(eq(water,315,7300),.65))
save('pulse',layer((fade(crop(metal,0,.47)),0,.67),(water,.06,.54),(latch[2],0,.34)))
save('shadow',layer((fade(crop(thunder,1.15,.72)),0,.72),(fade(crop(motor,4.8,.32)[::-1]),.04,.32)))
save('end',layer((fade(crop(motor,8.9,1.1)),0,.43),(latch[4],.86,.65)))
save('boss_ring',layer((fade(crop(thunder,.07,1.10)),0,.90),(fade(crop(metal,0,.36)),.27,.40)))
save('boss_rush',layer((fade(crop(metal,0,.29)),0,.67),(fade(crop(metal,0,.31)[::-1]),.19,.54),(water,.30,.45)))
save('boss_breath',layer((fade(crop(thunder,2.7,1.22)),0,.64),(latch[5],.62,.53)))
