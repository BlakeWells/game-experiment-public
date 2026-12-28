import os,sys; HERE=globals().get('HERE') or os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
# Draws every hallway side and stairwell of the two floors and writes their scenes.
# The north side of floor 25 (scenes/hallway.tscn) is older and made by scene_gen.py; it only gets a few changes here.
import numpy as np, sys
from PIL import Image
G=os.path.dirname(os.path.dirname(HERE[:-1]))+'/'; O=G+'art/'
hx=lambda c:np.array(list(bytes.fromhex(c)),np.uint8)
OLD=np.array(Image.open(HERE+'hallway_wall_old.png').convert('RGB'))
H,CE,FT,FB=400,85,292,342
# one look for each floor: plaster, seams, skirting, floor, floor joints
LOOK={22:('a89f92','9d9488','1f1a1a','5e3f3d','583b39'),21:('83919a','6f7d87','1f272c','4c5860','3d484f'),20:('a5a79c','8f9187','1c2422','6b6f6c','575b58'),25:('b9aea1','9b9187','23272e','626a74','4e555f'),24:('9aa094','7f877c','2a2f2c','5b5f60','474c4e'),26:('b3aa9c','aaa193','23272e','46555a','43525600'[:6])}
class Wall:
    def __init__(s,w,floor,seed):
        s.w,s.floor=w,floor; s.wall,s.seam,s.skirt,s.ground,s.joint=LOOK[floor]; s.rng=np.random.default_rng(seed)
        s.R=np.zeros((H,w,3),np.uint8); s.R[:]=hx('08090b'); s.box(0,CE,w,284,s.wall)
        for x in range(54,w,108): s.box(x,CE,x+1,284,s.seam)
        if floor==24: # painted panel below, water has come through from above
            s.box(0,238,w,284,'6f786f'); s.box(0,236,w,238,'4c544e')
        if floor==22: # dark walnut in wide panels between two brass lines, and red carpet
            s.box(0,232,w,284,'4c342a'); s.box(0,230,w,232,'b59a5c'); s.box(0,232,w,233,'34221b'); s.box(0,281,w,282,'8a7443')
            for x in range(4,w,54): s.box(x,239,x+46,276,'563c31'); s.box(x,239,x+46,240,'34221b'); s.box(x,239,x+1,276,'34221b'); s.box(x,275,x+46,276,'6e4e3f'); s.box(x+45,239,x+46,276,'6e4e3f')
        if floor==21: # the water stood up to the hip, and left a line
            s.box(0,244,w,284,'65747c'); s.box(0,240,w,244,'56646c'); r=np.random.default_rng(seed)
            for x in range(w): d=int(3+2.5*np.sin(x/37.)+1.5*np.sin(x/11.)); s.box(x,240-d,x+1,241-d,'4a575f'); s.box(x,241-d,x+1,244,'5c6a72')
            for x in range(20,w,34): s.box(x,250+int(r.integers(0,22)),x+int(r.integers(5,16)),251+int(r.integers(0,22)),'596870')
        if floor==20: # green stone below a brass line: people were meant to wait here
            s.box(0,226,w,284,'3f5048'); s.box(0,222,w,226,'a58d54'); s.box(0,222,w,223,'c4ab6c'); s.box(0,226,w,227,'2c3a34')
            for x in range(30,w,60): s.box(x,227,x+1,284,'33423b')
            r=np.random.default_rng(seed); [s.box(x,y,x+int(r.integers(3,12)),y+1,'4c5f56') for x,y in zip(r.integers(0,w,w//9),r.integers(230,282,w//9))]
        if floor==26: # walnut below a brass line, and carpet
            s.box(0,232,w,284,'5d4032'); [s.box(x,234,x+1,284,'4a3228') for x in range(6,w,12)]; s.box(0,230,w,232,'b59a5c'); s.box(0,232,w,233,'4a3228')
        s.box(0,284,w,290,s.skirt); s.box(0,290,w,292,'3d434c'); s.ceiling(); s.ground_()
    def box(s,x0,y0,x1,y1,c): s.R[max(y0,0):y1,max(x0,0):x1]=hx(c)
    def ceiling(s):
        w=s.w; b=s.box; b(0,77,w,81,'79818a'); b(0,81,w,85,'626a74'); b(0,40,w,77,'101216'); b(0,46,w,66,'2f343c'); b(0,46,w,48,'4e555f'); b(0,63,w,66,'191c22')
        for x in range(28,w,84): b(x,44,x+4,68,'3d434c'); b(x+4,44,x+5,68,'191c22')
        b(0,70,w,72,'47342a'); b(0,73,w,75,'23272e'); b(0,22,w,40,'191c22'); b(0,38,w,40,'2f343c')
        for x in range(240,w,420):
            b(x,52,x+30,60,'101216')
            for k in range(0,30,4): b(x+k,52,x+k+2,60,'3d434c')
    def ground_(s):
        w=s.w; f=np.tile(hx(s.ground).astype(float),(FB-FT,w,1)); f*=(1+.035*(s.rng.random((17,w//4+1))-.5).repeat(3,0).repeat(4,1)[:FB-FT,:w])[...,None]; s.R[FT:FB]=f
        for x in range(-40,w+80,56):
            for y in range(FT,FB):
                X=int(x-(y-FT)*.8)
                if 0<=X<w: s.R[y,X]=hx(s.joint)
        for y in(FT+13,FT+30) if s.floor not in(22,26) else(): s.R[y]=s.R[y]*.88
        s.box(0,FB,w,FB+3,'3d434c'); s.box(0,FB+3,w,FB+26,'23272e'); s.box(0,FB+10,w,FB+12,'191c22'); s.box(0,FB+26,w,FB+28,'101216')
    def copy(s,x0,x1,y0,y1,to):
        p=OLD[y0:y1,x0:x1].copy(); m=np.abs(p.astype(int)-hx('b9aea1').astype(int)).sum(2)<26; t=s.R[y0:y1,to:to+x1-x0]; p[m]=t[m]; s.R[y0:y1,to:to+x1-x0]=p
    def door(s,x): s.copy(254,322,137,292,x-5); s.copy(330,354,184,226,x+71)
    def slats(s,x0,x1):
        for i in range(x0,x1): s.R[CE:284,i]=OLD[120,1168+(i-x0)%6]
    def picture(s,x,k=0): a=(150,1316)[k]; n=(54,68)[k]; s.copy(a,a+n,168,215,x)
    def lift(s,x): s.copy(504,652,CE,292,x-22)
    def cabinet(s,x): s.copy(700,786,150,284,x)
    def notices(s,x): s.copy(664,692,176,212,x)
    def niche(s,x,w=66):
        # a recess for the pipes: the wall goes on inside it, darker, with no frame, so nobody takes it for a door
        b=s.box; back=s.R[137:292,x:x+w].astype(float)*.56; e=9
        s.R[137:292,x:x+w]=back
        for i in range(e): # the sides run to the back, and the light comes from above on the right
            t,bt=137,292-i//2
            s.R[t:bt,x+i]=s.R[t:bt,x+i]*.55; s.R[t:bt,x+w-1-i]=s.R[t:bt,x+w-1-i]*1.38
        b(x,137,x+w,143,'191c22'); b(x+e,286,x+w-e,292,'3d434c'); b(x+e,285,x+w-e,286,'191c22')
        for px,c,h in((x+w-24,'59616b','7c858e'),(x+w-32,'6b4a3a','8a6650')): b(px,143,px+5,286,c); b(px+1,143,px+2,286,h); b(px+5,143,px+6,286,'191c22'); [b(px-1,y,px+6,y+4,h) or b(px-1,y+3,px+6,y+4,'23272e') for y in(164,232)]
        for a in(x-1,x+w): s.R[137:292,a]=np.minimum(s.R[137:292,a]*1.14,255)
        s.R[136,x-1:x+w+1]=np.minimum(s.R[136,x-1:x+w+1]*1.1,255)
    def stain(s,x,w,h):
        n=np.interp(np.arange(w),np.arange(0,w+14,14),s.rng.random(len(np.arange(0,w+14,14))))
        for i in range(w):
            d=int(h*(np.sin(np.pi*(i+.5)/w)**.5)*(.55+.45*n[i])); c=s.R[CE:CE+d,x+i].astype(float)
            if d>2: k=np.linspace(.76,.93,d)[:,None]; k[-2:]=.8; s.R[CE:CE+d,x+i]=c*k
    def shade(s): # both ends disappear round a corner: a pillar, then the dark
        for a,d in((0,1),(s.w-1,-1)):
            for i in range(16): s.R[CE:FT,a+d*i]=hx('0a0b0e') if i<8 else hx('3d434c') if i<14 else hx('191c22')
    def save(s,n):
        a=np.dstack([s.R,np.full((H,s.w),255,np.uint8)])
        for x0,x1,y0,y1 in getattr(s,'holes',[]): a[y0:y1,x0:x1]=0
        Image.fromarray(a).save(O+n+'.png')
size=lambda n:Image.open(O+n+'.png').size
_al={}
def alpha(n):
    if n not in _al: _al[n]=np.array(Image.open(O+n+'.png').convert('RGBA'))[...,3]>0
    return _al[n]

class Scene:
    def __init__(s): s.ext=[]; s.nodes=[]; s.sprs=[]; s.busy=[]; s.later=[]; s.rnd=np.random.default_rng(5); s.nl=0
    # The nearest x to `x` where a thing of that size on the wall covers nothing: no sprite, no door, no window.
    def free(s,x,w,y0,y1,lo,hi,soft=()):
        import math
        def ok(a,b,hard):
            if a<lo or b>hi or any(a<q and b>p for p,q in s.busy) or (hard and any(a<q and b>p for p,q in soft)): return False
            for tex,sx,sy in s.sprs:
                i=alpha(tex); c=i[max(0,y0-sy):max(0,y1-sy),max(0,a-sx):max(0,b-sx)]
                if c.size and c.any(): return False
            return True
        for hard in(1,0):
            for d in range(0,900,2):
                for k in((x,) if d==0 else (x-d,x+d)):
                    if ok(int(k-w/2),int(k+w/2),hard): return int(k)
        print('NO ROOM for something at',x,lo,hi); return int(x)
    def litter(s,x0,x1,kinds,foot=None):
        for k in kinds:
            for _ in range(40):
                lx=int(s.rnd.integers(int(x0),max(int(x0)+1,int(x1))))
                if not any(a<lx<b for a,b in getattr(s,'covered',[])): break
            s.nl+=1; s.use(f'Litter{s.nl}','litter',lx,foot or int(s.rnd.integers(301,319)),kind=k)
    def some(s,n): return [str(v) for v in s.rnd.choice(['cup','box','can','paper','bottle','peel','news','takeout','bag','rag','sock','paper','can','cup'],n)]
    def res(s,p,t):
        if (p,t) not in s.ext: s.ext.append((p,t))
        return f'ExtResource("{s.ext.index((p,t))+1}")'
    T=lambda s,n:s.res(f'res://art/{n}.png','Texture2D'); G=lambda s,n:s.res(f'res://scripts/{n}.gd','Script')
    def node(s,name,typ,parent='.',groups=None,**k):
        s.nodes.append(f'[node name="{name}" type="{typ}"'+(f' parent="{parent}"' if parent else '')+(f' groups=[{", ".join(chr(34)+g+chr(34) for g in groups)}]' if groups else '')+']\n'+''.join(f'{a} = {val(b)}\n' for a,b in k.items()))
    def spr(s,name,tex,x,y,layer=1,groups=None,**k): s.sprs.append((tex,int(x),int(y))) if not tex.startswith('wall_') or tex=='wall_camera' else None; s.node(name,'Sprite2D','.',groups,visibility_layer=layer,texture=s.T(tex),centered=False,position=V(x,y),**k)
    def text(s,name,t,x,y,c,z=1,groups=None): s.node(name,'Node2D','.',groups,visibility_layer=1,position=V(x,y),script=s.G('pixel_text'),text=Q(t),color=C(c),pixel_size=z)
    def scr(s,name,x,y,w,h,c,groups=None): s.node(name,'ColorRect','.',groups,visibility_layer=5,offset_left=float(x),offset_top=float(y),offset_right=float(x+w),offset_bottom=float(y+h),color=C(c))
    def light(s,name,x,y,**k): s.node(name,'Node2D','.',position=V(x,y),script=s.G('pixel_light'),**k)
    def use(s,name,script,x,y,**k): s.node(name,'Node2D','.',visibility_layer=1,position=V(x,y),script=s.G(script),**k)
    def spot(s,name,x): s.node(name,'Marker2D',position=V(x,316))
    def save(s,n):
        sh=s.res('res://shaders/sway.gdshader','Shader')
        open(G+f'scenes/{n}.tscn','w').write('[gd_scene format=3]\n\n'+''.join(f'[ext_resource type="{t}" path="{p}" id="{i+1}"]\n' for i,(p,t) in enumerate(s.ext))+f'\n[sub_resource type="ShaderMaterial" id="sway"]\nshader = {sh}\n\n[sub_resource type="ShaderMaterial" id="sway_fig"]\nshader = {sh}\nshader_parameter/strength = 1.8\nshader_parameter/speed = 0.7\n\n'+'\n'.join(s.nodes))
import os
has=lambda n:os.path.exists(G+f'scripts/{n}.gd')
class Raw(str): pass
V=lambda x,y:Raw(f'Vector2({x}, {y})'); Q=lambda t:Raw(f'"{t}"'); N=lambda p:Raw(f'NodePath("../{p}")')
C=lambda h:Raw('Color(%s, 1)'%', '.join('%.3f'%(int(h[i:i+2],16)/255) for i in(0,2,4)))
def val(v):
    if isinstance(v,Raw) or (isinstance(v,str) and v.startswith('ExtResource')): return v
    if isinstance(v,bool): return str(v).lower()
    esc=lambda t: '"'+t.replace('"','\\"')+'"'
    if isinstance(v,str): return esc(v)
    if isinstance(v,(list,tuple)): return 'PackedStringArray(%s)'%', '.join(esc(l) for l in v)
    return v
W1,W2=Raw('Color(1, 1, 0.95, 1)'),Raw('Color(1, 0.8, 0.55, 1)')
SIDES=['north','east','south','west']; path=lambda n:f'res://scenes/{n}.tscn'
where=lambda f,i:'hallway' if (f,i%4)==(25,0) else f'hall_{f}_{SIDES[i%4]}'
FRONT=('sofa','rubbish_bag','suitcase','pushchair','burst_case','sleeping_bag','wet_floor','plant_pot','cooler','barrier','floodlight','police_barrier','sandbags_low')

def hall(floor,side,width,parts,near,seed,power=False):
    i=SIDES.index(side); name=where(floor,i); w=Wall(width,floor,seed); s=Scene(); s.rnd=np.random.default_rng(seed*7+floor); w.shade(); PILES={'rubbish':6,'trash':3,'papers':3,'empty_bottles':3}
    s.node(side.capitalize()+'Hall','Node2D',None,visibility_layer=15,script=s.G('level'),width=float(width),walk_from=14.0,walk_to=float(width-14),power=power,gloom=0.02,haze=1.8,lamps_work_by_day=True,
        place_name=side.capitalize()+' hall',floor_number=floor,left_to=path(where(floor,i+3)) if (floor,side)!=(26,'west') else '',right_to=path(where(floor,i+1)) if (floor,side)!=(26,'north') else '',near_things=near,**({'window_top':105.0,'city_y':112.0,**({'daylight':.45} if floor==22 else {})} if any(p[0]=='big_window' for p in parts) else {'window_top':132.0,'city_y':66.0} if any(p[0]=='small_window' for p in parts) else {}))
    s.spr('Wall','wall_'+name,0,0); n={}
    def nm(k): n[k]=n.get(k,0)+1; return f'{k}{n[k]}'
    for kind,x,*o in parts:
        o=o[0] if o else {}
        if kind=='slats': w.slats(x,x+o)
        elif kind=='picture': w.picture(x,o or 0)
        elif kind=='stain': w.stain(x,*o)
        elif kind=='notices': w.notices(x)
        elif kind=='lift':
            w.lift(x); s.spr('LiftDoorLeft','lift_door_l',x,160); s.spr('LiftDoorRight','lift_door_r',x+45,160)
            s.text('LiftDisplay',f'v {floor}',x+32,143,'d99a4e',1,['needs_power']); s.light('DisplayGlow',x+44,145,kind=1,color=Raw('Color(1, 0.55, 0.18, 1)'),energy=0.45,reach=14.0)
            s.use('LookLift','lift',x+45,200,grab=V(54,74),label_at=V(0,-30),left=N('LiftDoorLeft'),right=N('LiftDoorRight'),display=N('LiftDisplay')); s.spot('FromLift',x+45)
        elif kind=='door':
            w.door(x); d=('Door'+o['no']) if 'to' in o else nm('Door'); s.spr(d,o.get('look','door'),x,143); s.text(d+'Number',o.get('plate',o['no']),x+74,187,'191c22')
            s.scr(d+'Lock',x+47,209,4,5,'8fc0bd'); s.light(d+'LockGlow',x+49,211,kind=1,color=Raw('Color(0.35, 1, 0.95, 1)'),energy=0.7,reach=7.0,needs_power=False)
            if o.get('boards'): s.spr(d+'Boards','boards',x-4,160)
            if 'to' in o: s.use('To'+o['no'],o['script'] if 'script' in o else 'locked_door' if 'lock' in o and has('locked_door') else 'room_door',x+29,200,where=o.get('where','Go in'),leads_to=path(o['to']),arrive_at='WayIn',label_at=V(0,-48),**(o.get('more',{}) if 'script' in o else {}),**(o['lock'] if 'lock' in o and has('locked_door') else {}),**({'leaf':N(d)} if 'lock' in o and has('locked_door') else {})); s.spot('From'+o['no'],x+29); o['no']=='Tech' and s.spot('FromMachine',x+29); s.light(d+'Gap',x+29,291,kind=2,color=Raw('Color(1, 0.68, 0.36, 1)'),energy=1.4,width=56.0,needs_power=False,switched_on=False)
            else: s.use(d+'Look','boarded_door' if o.get('boards') else o.get('script','look_at'),x+29,200,verb=o.get('verb','Try door'),grab=V(30,74),mark_at=V(20,14),lines=o.get('lines',['Locked.']),label_at=V(0,-48),**o.get('more',{}))
        elif kind=='stairs':
            d=nm('Stairs'); s.spr(d,'stair_door',x,132); s.spr(d+'Sign','exit_sign',x+29,112); s.spr(d+'Shine','exit_sign',x+29,112,4,modulate=Raw('Color(0.35, 1, 0.75, 1)'))
            s.light(d+'Glow',x+38,119,kind=1,color=Raw('Color(0.12, 0.62, 0.42, 1)'),energy=0.62,reach=24.0,needs_power=False); s.text(d+'Number',str(floor),x+106,128,'79818a',5)
            if 'to' in o: s.use('ToStairs',o.get('script','room_door'),x+38,200,where='Stairwell',leads_to=path(o['to']),arrive_at='WayIn',grab=V(38,80),mark_at=V(22,43),label_at=V(0,-50),**o.get('more',{})); s.spot('FromStairs',x+38)
            else: s.use(d+'Look',o.get('script','look_at'),x+38,200,verb=o.get('verb','Try door'),grab=V(38,80),mark_at=V(22,43),lines=o['lines'],label_at=V(0,-50))
        elif kind=='big_window': # four panes above the panelling, with a sill: daylight for the hall
            w.box(x-7,100,x+251,230,'3d434c'); w.box(x-4,102,x+248,228,'191c22'); w.box(x-10,227,x+254,232,'bdbfbd'); w.box(x-10,231,x+254,233,'838a91'); panes=[(x+i*62,x+i*62+58) for i in range(4)]; w.holes=getattr(w,'holes',[])+[(a,b,105,226) for a,b in panes]
            day=nm('DayWindow'); day='DayWindow' if day=='DayWindow1' else day
            s.node(day,'Node2D','.',script=s.G('window_light'),panes=Raw('PackedVector2Array(%s)'%', '.join(f'{a}, {b}' for a,b in panes)),open=1.0)
            if floor!=22: s.use('LookOutWindow','hall_window',x+122,190,window=N('DayWindow'),glass_top=105.0,glass_bottom=226.0,reach=70.0,label_at=V(0,-30),grab=V(122,60),mark_at=V(0,10))
            if name=='hall_26_north': # where the soldiers come in
                s.spr('WorkLamp1','work_lamp',x-24,206); s.light('WorkLamp1Light',x-2,214,kind=1,color=Raw('Color(0.93, 0.97, 1, 1)'),energy=.9,reach=150.0,needs_power=False,switched_on=False); s.spr('WorkLamp2','work_lamp',x+224,206); s.light('WorkLamp2Light',x+246,214,kind=1,color=Raw('Color(0.93, 0.97, 1, 1)'),energy=.9,reach=150.0,needs_power=False,switched_on=False)
                s.use('WindowRope','army_rope',x+91,200,leads_to=path('roof'),arrive_at='FromRope',lamps=Raw('[NodePath("../WorkLamp1"), NodePath("../WorkLamp1Light"), NodePath("../WorkLamp2"), NodePath("../WorkLamp2Light")]'),grab=V(26,70),label_at=V(0,-60),reach=30.0); s.spot('FromRope',x+91)
        elif kind=='small_window': # two narrow panes high up in the wall: hardly any light, but one sees what is out there
            y0,y1=132,186; w.box(x-5,y0-5,x+91,y1+5,'3d434c'); w.box(x-3,y0-3,x+89,y1+3,'191c22'); w.box(x-8,y1+4,x+94,y1+8,'bdbfbd'); w.box(x-8,y1+7,x+94,y1+9,'838a91'); panes=[(x,x+41),(x+45,x+86)]; w.holes=getattr(w,'holes',[])+[(a,b,y0,y1) for a,b in panes]
            s.node(nm('SmallWindow'),'Node2D','.',script=s.G('window_light'),panes=Raw('PackedVector2Array(%s)'%', '.join(f'{a}, {b}' for a,b in panes)),open=1.0)
        elif kind=='niche': w.niche(x); d=nm('Niche'); s.use(d,'closet',x+33,298,bare=True,grab=V(33,76),grab_at=V(0,-78),mark_at=V(0,-70),label_at=V(0,-150))
        elif kind=='cupboard':
            d=nm('Cupboard'); s.spr(d+'Inside','closet_inside',x,132); s.light(d+'Peek',x+52,196,kind=1,color=Raw('Color(0.5, 0.62, 0.8, 1)'),energy=0.4,reach=16.0,needs_power=False,switched_on=False)
            s.use(d,'closet',x+52,298,peek=N(d+'Peek'),grab=V(44,80),grab_at=V(0,-78),mark_at=V(0,-70),label_at=V(0,-150))
        elif kind=='lamp':
            d=nm('Lamp'); s.spr(d,'lamp',x-8,83); s.node(d+'Tube','ColorRect','.',['needs_power'],visibility_layer=5,offset_left=x-7.0,offset_top=84.0,offset_right=x+7.0,offset_bottom=87.0,color=o.get('c',W1))
            s.light(d+'Light',x,85,switched_on=o.get('on',True),color=o.get('c',W1),energy=o.get('e',.85),reach=330.0,flicker=o.get('f',0),shine=N(d+'Tube'))
        elif kind=='look': s.use(nm('Look'),'look_at',x,o.get('y',270),verb=o['verb'],lines=o['lines'],grab=o.get('grab',V(30,26)),label_at=V(0,-24))
        elif kind=='axe_case' : s.spr('AxeCase',kind,x,o['y']); s.use('InAxeCase','stash',x+size(kind)[0]//2,o['y']+size(kind)[1]//2,what='glass case',holds=['fire_axe'],reach=30.0,label_at=V(0,-24))
        elif kind=='stash': s.use(nm('Stash'),'stash',x,o.get('y',270),what=o['what'],holds=o['holds'],reach=o.get('reach',34.0),label_at=V(0,-20),mark_at=V(0,10))
        elif kind=='box': # the switch of this section, broken, and the light switch for its lamps
            if has('junction_box'): s.use('JunctionBox','junction_box',x,200,label_at=V(0,-34))
            s.later.append(('LightSwitch',x+40,dict(what='hallway lights',lights=Raw('Array[NodePath]([%s])'%', '.join(f'NodePath("../Lamp{i+1}Light")' for i in range(sum(p[0]=='lamp' for p in parts)))),reach=20.0,label_at=V(0,-14),grab=V(10,12))))
        elif kind in PILES: s.litter(x-40,x+size(kind)[0]+40,{'papers':['paper','news','paper'],'empty_bottles':['bottle','can','bottle']}.get(kind) or s.some(PILES[kind]))
        elif kind=='bin': s.spr(nm('BinPic'),'bin',x,240); s.use(nm('Bin'),'bin',x+17,270,reach=24.0,label_at=V(0,-50))
        elif kind=='alarm_lamp': d=nm('AlarmLamp'); s.spr(d,'alarm_lamp',x-7,96); s.light(d+'Light',x,104,kind=1,color=Raw('Color(1, 0.24, 0.16, 1)'),energy=.5,reach=78.0,needs_power=False,can_falter=False)
        elif kind=='deadlift': # the second elevator, which went on down to the lobby
            w.lift(x); s.spr('DeadLiftLeft','lift_door_l',x,160); s.spr('DeadLiftRight','lift_door_r',x+45,160); s.spr('DeadLiftBoards','boards',x+7,166)
            s.use('LookDeadLift','look_at',x+45,200,verb='Look at the elevator',lines=o['lines'],grab=V(54,74),label_at=V(0,-30))
        elif kind=='glow': s.light(nm('Glow'),x,o['y'],kind=1,color=Raw(o['c']),energy=o.get('e',.6),reach=float(o['reach']),needs_power=o.get('power',True))
        elif kind=='text': s.text(nm('Text'),o[0],x,o[1],o[2],o[3])
        elif kind=='water': s.use(nm('Water'),'live_water',x,316,half=float(o.get('half',58))); s.light(nm('WaterGlow'),x+8,304,kind=1,color=Raw('Color(0.55, 0.85, 1, 1)'),energy=0.55,reach=54.0)
        elif kind=='glass': s.use(nm('Glass'),'broken_glass',x,318,half=float(o.get('half',52)))
        elif kind=='shutter': s.use('Shutter','shutter',x,0)
        elif kind=='low_gap': s.use('LowGap','low_gap',x,0)
        elif kind=='gate' and has('gate'): s.use('Gate','gate',x,0,wall_width=12.0,doorway_top=85.0,mark_at=V(6,205),label_at=V(6,140),reach=46.0,**o)
        elif kind=='blockade': s.use('Blockade','blockade',x,0,picture=s.T('barricade')) if has('blockade') else s.spr('Blockade','barricade',x,300-size('barricade')[1],3)
        elif kind=='camera': s.use(nm('Camera'),'wall_camera',x,112,label_at=V(0,-10),camera_name=f'{floor} {side}') if has('wall_camera') else s.spr(nm('Camera'),'wall_camera',x,100)
        elif kind=='exit': # the way out of the two floors
            d='Exit'; s.spr(d,'stair_door',x,132); s.spr(d+'Sign','exit_sign',x+29,112); s.text(d+'Number',str(floor),x+106,128,'79818a',5); s.scr(d+'Lock',x+80,196,7,10,'b0483c',['needs_power'])
            s.use('ExitDoor','exit_door' if has('exit_door') else 'look_at',x+38,200,grab=V(38,80),mark_at=V(44,0),label_at=V(0,-50),**({} if has('exit_door') else {'verb':'Try door','lines':['An electric lock. It needs power.']}))
        elif kind=='sign': s.text(nm('Sign'),o,x,150,'5f594f' if floor>24 else '565c53',2)
        else: # furniture and rubbish: `foot` is how low it stands
            tw,th=size(kind); o=o if isinstance(o,dict) else {}; sway={'plants':1}.get
            s.spr(nm(kind.title().replace('_','')),kind,x,o.get('y',o.get('foot',300)-th),3 if kind in FRONT or kind.startswith('fig') or kind=='plant_stems' else 1,['plants'] if kind in('plant_stems','fig_leaves') else None,**({'flip_h':True} if o.get('flip') else {}),**({'material':Raw(f'SubResource("{"sway" if kind=="plant_stems" else "sway_fig"}")')} if kind in('plant_stems','fig_leaves') else {}))
    for k,x,*_ in parts:
        if k in('door','lift','stairs','exit','big_window','small_window','niche','shutter','low_gap','cupboard','box','picture'): a,b={'door':(-6,100),'lift':(-24,128),'deadlift':(-24,128),'stairs':(-4,84),'exit':(-4,94),'niche':(0,66),'big_window':(-10,254),'small_window':(-8,94),'cupboard':(0,104),'shutter':(-30,30),'low_gap':(-70,80),'box':(-24,24),'picture':(0,70)}[k]; s.busy.append((x+a,x+b))
    for n_,x,k_ in [(q[0],q[1],q[2]) for q in s.later]: s.use(n_,'light_switch',s.free(x,15,202,224,20,width-20),214,**k_)
    s.litter(60,width-60,s.some(max(3,width//330)))
    s.spot('FromLeft',14); s.spot('FromRight',width-14); w.save('wall_'+name); s.save(name)

if __name__=='__main__': pass
