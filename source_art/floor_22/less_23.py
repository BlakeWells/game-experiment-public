# The upper storeys of floor 22 take up one apartment on each side of floor 23: takes their doors out of its halls and closes
# the wall. Can be run again.   python3 less_23.py
import os,re
import numpy as np
from PIL import Image
G=os.path.dirname(os.path.abspath(__file__))+'/../../'
GONE={'west':('2302',900,'T. Vandermeer, 2201'),'north':('2305',1430,'G. Vance, 2202'),'east':('2307',1080,'H. Sorensen, 2203'),'south':('2309',1230,'Gen. A. Whitlock, 2204')}
for side,(no,x,who) in GONE.items():
    f=G+f'scenes/hall_23_{side}.tscn'; t=open(f).read()
    if f'name="Door{no}"' not in t: print(side,'is done'); continue
    t=re.sub(rf'\[node name="(?:Door{no}\w*|To{no}|From{no})".*?(?=\n\[node|\Z)\n','',t,flags=re.S)
    t=re.sub(rf'(\[node name="Bricked".*?)(?=\n\[node|\Z)\n','',t,flags=re.S)
    script=re.search(r'path="res://scripts/look_at.gd" id="([^"]+)"',t)
    if not script:
        k=t.index('[ext_resource'); t=t[:k]+'[ext_resource type="Script" path="res://scripts/look_at.gd" id="bricked"]\n'+t[k:]; script='bricked'
    else: script=script[1]
    lines='"There was a door here. Now there is fresh plaster, and behind it the upper floor of somebody on 22.", "The plate is still on: %s. Bought for twice the price, the week it began."'%who
    node=f'[node name="Bricked" type="Node2D" parent="."]\nvisibility_layer = 1\nposition = Vector2({x+29}, 210)\nscript = ExtResource("{script}")\nverb = "Look at the wall"\nlines = PackedStringArray({lines})\nreach = 26.0\nlabel_at = Vector2(0, -40)\ngrab = Vector2(30, 70)\n\n'
    k=t.index('[node name="FromLeft"'); t=t[:k]+node+t[k:]; open(f,'w').write(t)
    p=G+f'art/wall_hall_23_{side}.png'; R=np.array(Image.open(p).convert('RGBA'))
    a,b=x-6,x+100 # the same wall, 108 further: that is how far the seams are apart
    best=[]
    for by in sorted(range(-1188,1189,108),key=abs):
        if by==0 or a+by<20 or b+by>R.shape[1]-20: continue
        src=R[137:292,a+by:b+by].astype(int); best.append((-round(float((np.abs(src-np.median(src,1)[:,None]).sum(2)<24).mean()),2),abs(by),by))
    best.sort(); plain,_,by=best[0]; plain=-plain; src=R[137:292,a+by:b+by].copy()
    print(side,'like',by,round(float(plain),3)); R[137:292,a:b]=src
    fresh=R[137:284,x-4:x+62].astype(float); low=fresh[:89]; low[...,:3]=np.minimum(low[...,:3]*1.05,255); fresh[:89]=low # paler, where the frame was
    R[137:284,x-4:x+62]=fresh.astype(np.uint8); R[137:226,x-4,:3]=R[137:226,x-4,:3]*.92; R[137,x-4:x+62,:3]=R[137,x-4:x+62,:3]*.92
    Image.fromarray(R).save(p)
