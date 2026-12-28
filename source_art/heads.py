# Where the head is in every picture of the survivor's sheets, and which way it looks: for masks, caps, hair and the woman.
from PIL import Image
import numpy as np
from scipy import ndimage as nd
import os
C=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../art/clothes/'); COLS=12; ROWS=16; FW,FH=100,140; MANY=190
CLIPS={"idle":[0,8],"start":[8,5],"walk":[13,16],"stop_a":[29,4],"stop_b":[33,4],"turn":[37,9],"pivot_a":[46,7],"pivot_b":[53,10],"run":[63,7],"run_stop":[70,7],"crouch":[77,3],"sneak":[80,8],"sneak_turn":[88,6],"hide":[94,4],"hide_breath":[98,3],"breath":[101,3],"low_breath":[104,3],"toward":[107,4],"to_back":[111,4],"away":[115,4],"lean":[119,3],"hide_idle":[122,4],"rail":[126,2],"rest":[128,2],"raise":[129,3],"mouth":[131,1],"cut":[132,5],"skid":[137,6],"step":[143,5],"drink":[148,7],"throw":[155,8],"kick":[163,6],"chop":[169,5],"climb":[174,4],"cringe":[180,5],"knock":[185,2],"sit":[187,3]}
def clip_of(i): return next(c for c,(a,n) in CLIPS.items() if a<=i<a+n)
def sheet(n): return np.array(Image.open(C+n+'.png').convert('RGBA'))
def cell(s,i): return s[i//COLS*FH:i//COLS*FH+FH,i%COLS*FW:i%COLS*FW+FW]
def empty(): return np.zeros((ROWS*FH,COLS*FW,4),np.uint8)
def save(s,n): Image.fromarray(s).save(C+n+'.png')
HEAD=sheet('head')
def hsv(a):
    f=a[...,:3].astype(float)/255; v=f.max(-1); d=v-f.min(-1); s=np.where(v>0,d/np.maximum(v,1e-6),0); return v,s
FRONTS={39,40,41,42,43,49,54,90,91,*range(94,101),*range(107,111),*range(122,126)}
class Head: pass
def find(i):
    a=cell(HEAD,i); on=a[...,3]>0
    if not on.any(): return None
    v,s=hsv(a); dark=on&(v<.24)
    l,k=nd.label(dark,np.ones((3,3))); z=np.bincount(l.ravel()); z[0]=0
    if not k: return None
    hair=l==z.argmax(); ys,xs=np.nonzero(hair); h=Head(); h.i=i; h.clip=clip_of(i)
    h.top=int(ys.min()); near=(np.arange(FH)[:,None]>=h.top-1)&(np.arange(FH)[:,None]<h.top+24)
    X0,X1=int(xs.min()),int(xs.max())
    band=np.zeros_like(on); band[max(0,h.top-1):h.top+22,max(0,X0-4):X1+6]=True
    skin=on&band&(v>.45)&(s>.2); l,k=nd.label(skin); z=np.bincount(l.ravel()); z[0]=0; skin=l==z.argmax() if k else skin&False
    h.hair=on&band&~(on&(v>.45)&(s>.2)); h.skin=skin; h.x0,h.x1=X0,X1; h.on=on&band
    up=skin.copy(); up[h.top+18:]=False
    h.back=skin[:h.top+15].sum()<26
    cx=(X0+X1)/2; sx=np.nonzero(up[h.top+6:h.top+18])[1]; h.cx=cx
    off=(sx.mean()-cx) if len(sx) else 0; h.off=off
    h.dir=0 if i in FRONTS else 1 if off>=0.3 or h.clip in('drink','throw','kick','chop','climb','hide_breath','cringe','knock','sit') and not h.back else -1
    if h.back: h.dir=0
    h.tilt=i in range(149,155)
    return h
HEADS={i:find(i) for i in range(MANY)}
if __name__=='__main__':
    for i,h in HEADS.items(): print(i,h and (h.clip,h.top,h.x0,h.x1,round(h.off,1),h.dir,h.back))
