"""The pilot's flight jacket with its fur collar, the cargo trousers and the laced boots, for him and for her, on every
pose: art/clothes/flight_*.png, under_flight_jacket.png, w_* and the icon_ and floor_ pictures. Nothing is generated.

    python3 source_art/flight_outfit/flight_outfit.py

drawn.png is what PixelLab made (edit-image-pixen, 1 generation for 3 or 4 pictures, with a finished pilot at the left of each
sheet so that all look the same): the shirt green, the trousers blue and the boots magenta, so that they can be told
apart. drawings.json says which pictures were drawn together. Each part then gets a few fixed tones, measured against the rest
of its drawing, so nothing flickers. her_cuts.png is how much narrower she is, row by row: left, right, and the middle.

Run cringe.py, knock_and_sit.py and kick_foot.py afterwards; they add the poses that are put together from others.
A new drawn pose: add it to drawn.png and drawings.json. Colours: the ramps below."""
import json
import os

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
G = os.path.join(HERE, "..", "..", "art", "clothes", "")
MIRROR = {91: 90, 92: 89, 93: 88}  # sneaking round: the second half is the first one mirrored


def S(name):
    return Image.open(G + name + ".png").convert("RGBA")


def cell(sheet, i):
    return sheet.crop((i % 12 * 100, i // 12 * 140, i % 12 * 100 + 100, i // 12 * 140 + 140))


def hsv(a):
    f=a[...,:3].astype(float)/255; v=f.max(-1); m=f.min(-1); d=v-m+1e-9; r,g,b=f[...,0],f[...,1],f[...,2]
    h=np.where(v==r,((g-b)/d)%6,np.where(v==g,(b-r)/d+2,(r-g)/d+4))*60; return h,d/(v+1e-9),v
LEATHER=[(34,20,18),(51,29,24),(72,41,30),(95,56,38),(118,71,45),(144,92,58)]
FUR=[(112,94,68),(150,130,96),(184,166,128),(208,193,156),(224,213,182)]
ZIP=[(104,106,112),(158,162,166)]
CARGO=[(35,34,28),(54,52,40),(74,71,53),(92,88,66),(108,103,78)]
BOOT=[(34,24,20),(60,41,30),(88,60,40),(114,79,50),(140,101,66)]
SKIN=[(230,196,168),(214,178,150),(202,168,136),(169,132,102),(118,86,66)]
E_,SHIRT,LEA,COL,ZI,TRO,BOO,SK,HA=range(9)
def isskin(a):
    h,s,v=hsv(a); return (a[...,3]>127)&((h<36)|(h>352))&(s>.16)&(s<.6)&(v>.42)
sheets={n:S(n) for n in('head','hair_black','neck','jacket','cargo','boots','tee_white')}
def old(n,i): return np.array(cell(sheets[n],i))
def hand_(i):
    f=old('jacket',i); return nd.binary_dilation((f[...,3]>0)&(np.abs(f[...,None,:3].astype(int)-np.array(SKIN)).sum(-1).min(-1)<14),iterations=2)
def person(i):
    p=cell(sheets['cargo'],i)
    for n in('boots','jacket','neck','head','hair_black'): p.alpha_composite(cell(sheets[n],i))
    return np.array(p)
def label(i,a):
    o=person(i); h,s,v=hsv(a); on=a[...,3]>127
    head=(old('head',i)[...,3]>0)|(old('hair_black',i)[...,3]>0)|(old('neck',i)[...,3]>0)
    hy,hx=np.nonzero(head); top=hy.min(); ys=np.arange(140)[:,None]*np.ones((1,100)); xs=np.arange(100)[None]*np.ones((140,1))
    L=np.zeros((140,100),int)
    os_=(np.abs(o[...,None,:3].astype(int)-np.array(SKIN)).sum(-1).min(-1)<14)&(o[...,3]>0)&~(old('boots',i)[...,3]>0); nearskin=nd.binary_dilation(os_,iterations=2)
    L[on&(h>75)&(h<168)&(s>.3)&(v>.16)]=SHIRT
    L[on&(h>185)&(h<250)&(s>.42)&(v>.16)]=TRO
    L[on&(h>285)&(h<350)&(s>.5)&(v>.16)]=BOO
    rest=on&(L==0)
    face=nd.binary_dilation(head,iterations=1)
    dark=v<.2
    # hair, brows and eyes
    hair=rest&head&((v<.3)|((s<.35)&(v<.5)))
    hair|=rest&(ys<top+15)&nd.binary_dilation(head,iterations=3)&(v<.3)&(s<.45)
    L[hair]=HA; rest&=~hair
    sk=rest&((isskin(a)&nearskin&~((h>33)&~os_)&(os_|((v>.6)&(s<.5))))|(os_&(v>.45)&(s<.6)&((h<36)|((s<.16)&(ys>top+34))))|(os_&(v>.5)&(h<33)))
    L[sk]=SK; rest&=~sk
    reach=nd.binary_dilation(head,iterations=22)
    fur=rest&(v>.42)&(h>24)&(h<75)&(s>.08)&(s<.62)&reach
    pale=rest&(s>.16)&(s<.46)&(v>.55)&((h<36)|(h>350))&~fur; near=nd.binary_dilation(fur,iterations=2)&reach; fur|=pale&near; pl=pale&~near; thin=pl&~nd.binary_opening(pl,np.ones((3,3)))&~nd.binary_dilation(hand_(i),iterations=2); L[pl]=SK; L[thin]=ZI; rest&=~pl
    fur=nd.binary_opening(fur,np.ones((2,2))); l,k=nd.label(nd.binary_dilation(fur,iterations=1)); 
    if k:
        z=np.bincount(l[fur],minlength=k+1); z[0]=0; fur&=z[l]>9
    L[fur]=COL; rest&=~fur
    zp=rest&(s<.34)&(v>.4); L[zp]=ZI; rest&=~zp
    inside=zp&(nd.convolve((L==COL).astype(int),np.ones((5,5),int))>11); L[inside]=COL
    white=(L==ZI)&(ys<top+34)&reach&nd.binary_opening(L==ZI,np.ones((3,3))); L[white]=COL
    le=rest&(~dark)&((h<40)|(h>340)); 
    foot=nd.binary_dilation(L==BOO,iterations=3)&(ys>nd.binary_dilation(L==TRO).nonzero()[0].mean() if (L==TRO).any() else False)
    L[le&foot]=BOO; L[le&~foot]=LEA; rest&=~le
    # what is nearly black belongs to whatever it touches most
    for _ in range(6):
        if not rest.any(): break
        cnt=np.stack([nd.convolve(((L==q)&on).astype(int),np.ones((3,3),int)) for q in range(9)]); cnt[0]=0; cnt[SHIRT]=cnt[SHIRT]*0; cnt[SK]=0; cnt[ZI]=0
        q=cnt.argmax(0); m=rest&(cnt.max(0)>0); L[m]=q[m]; rest&=~m
    lost=(L==SK)&~head&~nd.binary_dilation(os_,iterations=1)&nd.binary_dilation(L==COL,iterations=2); L[lost]=COL
    gone=(L==SK)&~head&(nd.convolve((L==COL).astype(int),np.ones((7,7),int))>12)&(ys>top+16)&~hand_(i); L[gone]=COL
    line=(L==SK)&~head&nd.binary_dilation(L==SHIRT,iterations=2)&~hand_(i); line&=~nd.binary_opening(L==SK,np.ones((3,3))); L[line]=ZI
    # single pixels
    for q in (LEA,TRO,BOO,COL,SHIRT,SK,ZI):
        l,k=nd.label(L==q,np.ones((3,3))); z=np.bincount(l.ravel()); z[0]=0; m=(L==q)&(z[l]<(4 if q!=SK else 3)); 
        if m.any():
            cnt=np.stack([nd.convolve((L==p).astype(int),np.ones((3,3),int)) for p in range(9)]); cnt[0]=0; cnt[q]=0; w=cnt.argmax(0); L[m]=w[m]
    return L
drawn = Image.open(os.path.join(HERE, "drawn.png")).convert("RGBA")
N = {int(i): (np.array(cell(drawn, int(i))), g) for i, g in json.load(open(os.path.join(HERE, "drawings.json"))).items()}
LAB = {i: label(i, a) for i, (a, _) in N.items()}
lum=lambda a:(a[...,:3]*np.array([.3,.59,.11])).sum(-1)
# where the tones of a drawing end, against its most common brightness
ENDS={LEA:(.42,.68,.90,1.12,1.5),COL:(.55,.76,.90,1.04),ZI:(.85,),TRO:(.45,.72,.97,1.25),BOO:(.42,.70,.97,1.35)}
RAMP={LEA:LEATHER,COL:FUR,ZI:ZIP,TRO:CARGO,BOO:BOOT}
CUT={}
groups={}
for i,(a,g) in N.items(): groups.setdefault(g,[]).append(i)
for g,ids in groups.items():
    for q in ENDS:
        vs=np.concatenate([lum(N[i][0])[LAB[i]==q] for i in ids])
        CUT[g,q]=vs
AIM={LEA:2.45,COL:2.7,ZI:.6,TRO:2.25,BOO:2.2}
for (g,q),vs in list(CUT.items()):
    e=np.array(ENDS[q])
    if len(vs)<8: CUT[g,q]=e*100; continue
    ms=np.median(vs)*np.linspace(.6,1.7,111)
    CUT[g,q]=e*ms[np.argmin([abs(np.digitize(vs,e*m).mean()-AIM[q]) for m in ms])]
def tone(i,q): 
    a,g=N[i]; return np.digitize(lum(a),CUT[g,q])
def nearest(a,m,ramp):
    r=np.array(ramp); p=a[m][:,:3].astype(int); a[m,:3]=r[((p[:,None]-r[None])**2).sum(2).argmin(1)]; a[m,3]=255
def blank(): return np.zeros((140,100,4),np.uint8)
def pieces(i):
    a,_=N[i]; L=LAB[i]; out={}
    def put(e,q,m=None):
        m=(L==q) if m is None else m
        e[m,:3]=np.array(RAMP[q],np.uint8)[tone(i,q)[m]]; e[m,3]=255
    J=blank(); 
    for q in(LEA,ZI,COL): put(J,q)
    fj=old('jacket',i); sk=L==SK
    hands=sk&~(old('head',i)[...,3]>0)&~(old('neck',i)[...,3]>0)&(nd.binary_dilation((fj[...,3]>0)&isskin(fj),iterations=3)|~nd.binary_dilation(old('head',i)[...,3]>0,iterations=6))
    J[hands]=a[hands]; nearest(J,hands,SKIN)
    K=blank(); put(K,COL)
    U=blank(); green=L==SHIRT; tee=old('tee_white',i); shirt=(tee[...,3]>0)&~isskin(tee)
    bad=green&~shirt; J[bad]=(*LEATHER[0],255)
    # the neckline: what is skin there comes from the head or from the T-shirt
    under=(green&shirt)|(sk&~hands)|((L==0)&False)|(J[...,3]>0); U[under]=255
    T=blank(); put(T,TRO); og=old('cargo',i); cov=np.isin(L,(LEA,ZI,COL,SHIRT,SK,BOO,HA)); m=(og[...,3]>0)&cov
    base=[(39,38,31),(58,56,43),(76,73,55),(92,88,66)]; g=og.copy(); 
    T[m]=g[m]; nearest(T,m,CARGO)
    # nothing may be open between the jacket and the trousers
    B=blank(); put(B,BOO)
    return dict(flight_jacket=J,flight_collar=K,under_flight_jacket=U,flight_trousers=T,flight_boots=B)
def build():
    O={i:pieces(i) for i in N}; A={}
    for n in ('flight_jacket','flight_collar','under_flight_jacket','flight_trousers','flight_boots'):
        s=np.zeros((2240,1200,4),np.uint8)
        for i in range(178):
            p=O[MIRROR[i]][n][:,::-1] if i in MIRROR else O[97 if i in(122,125) else i][n] if i in O or i in(122,125) else None
            if i in(123,124): q=O[97][n]; p=np.concatenate([q[1:78],q[77:]])
            if p is not None: s[i//12*140:i//12*140+140,i%12*100:i%12*100+100]=p
        A[n]=s
    return A
cuts = np.array(Image.open(os.path.join(HERE, "her_cuts.png")))
def narrow(s):
    o=np.zeros_like(s)
    for i in range(cuts.shape[1]):
        Y,X=i//12*140,i%12*100; a=s[Y:Y+140,X:X+100]; b=o[Y:Y+140,X:X+100]
        for y in range(140):
            L,R,ax=(int(v) for v in cuts[y,i])
            if L==R==0: b[y]=a[y]; continue
            b[y,ax-3:ax+4]=a[y,ax-3:ax+4]; e=ax+4; b[y,e:100-R]=a[y,e+R:100]; e=ax-3; b[y,L:e]=a[y,0:e-L]
    return o
def beside_the_waist(s):
    "her trousers do not stick out beside a T-shirt"
    tee=np.array(S('w_tee_white'))
    for i in list(range(63))+list(range(94,104))+list(range(107,126))+list(range(143,148))+list(range(155,163))+list(range(169,174)):
        Y,X=i//12*140,i%12*100; c=s[Y:Y+140,X:X+100]; b=tee[Y:Y+140,X:X+100]; w=(b[...,3]>0)&(np.ptp(b[...,:3].astype(int),2)<20)
        for y in np.nonzero(w.any(1))[0]:
            if int(cuts[y,i,0])+int(cuts[y,i,1])>1: x=np.nonzero(w[y])[0]; c[y,:x.min()]=0; c[y,x.max()+1:]=0
A=build()
for n,a in A.items():
    Image.fromarray(a).save(G+n+'.png'); s=narrow(a)
    if n=='flight_trousers': beside_the_waist(s)
    if n=='flight_collar': s[np.array(S('w_hair_black'))[...,3]>0]=0 # her hair falls over it
    Image.fromarray(s).save(G+'w_'+n+'.png')
def one(n,i=42):
    q=A[n][i//12*140:i//12*140+140,i%12*100:i%12*100+100].copy()
    p=q[...,None,:3].astype(int); SK=np.array([(230,196,168),(214,178,150),(202,168,136),(169,132,102),(118,86,66)]); q[np.abs(p-SK).sum(-1).min(-1)==0]=0
    l,_=nd.label(q[...,3]>0,np.ones((3,3))); z=np.bincount(l.ravel()); q[z[l]<30]=0; im=Image.fromarray(q); return im.crop(im.getbbox())
for n,i in(('flight_jacket',42),('flight_trousers',42),('flight_boots',0)):
    im=one(n,i)
    if im.height>50: im=im.resize((im.width*44//im.height,44),0)
    if im.width>46: im=im.resize((44,im.height*44//im.width),0)
    im.save(G+f'icon_{n}.png'); print(n,im.size)
    if n=='flight_boots': im.save(G+f'floor_{n}.png')
def fold(r,n,fur=None):
    f=np.zeros((8,20,4),np.uint8); f[...,3]=255; f[0:3,1:19,:3]=r[0]; f[3,:,:3]=r[2]; f[4:7,:,:3]=r[1]; f[7,:,:3]=r[2]; f[1,4:12,:3]=r[1]; f[0,0]=f[0,19]=f[1,0]=f[2,19]=0
    if fur: f[0:3,6:14,:3]=fur[0]; f[2,6:14,:3]=fur[1]; f[4:7,10,:3]=(158,162,166)
    Image.fromarray(f).save(G+f'floor_{n}.png')
fold([(118,71,45),(95,56,38),(51,29,24)],'flight_jacket',[(224,213,182),(184,166,128)])
fold([(92,88,66),(74,71,53),(35,34,28)],'flight_trousers')
