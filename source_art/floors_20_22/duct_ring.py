# Draws the ventilation of every floor and writes its scenes: one stretch of tin behind each hall, joined round the corners.
# Replaces ducts.py. Reads the tables of scripts/building.gd, so change VENTS, DROPS and RISERS there and run this again:
#   python3 duct_ring.py <folder of the game> [floor ...]
import re,sys
import numpy as np
from PIL import Image
G=sys.argv[1].rstrip('/')+'/'; H=400; TOP,FT,LIP=228,292,334
B=open(G+'scripts/building.gd').read()
hx=lambda c:np.array(list(bytes.fromhex(c)),np.uint8)
def table(name): return B[B.index(name):].split('\n}\n')[0].split('\n]\n')[0]
WIDTHS={n:float(w) for n,w in re.findall(r'"(\w+)": ([\d.]+)',table('static var WIDTHS'))}
HALL={r:(n,h) for r,n,h in re.findall(r'"(\w+)": \["(\w+)", "(\w+)"',table('static var ROOMS'))}
VENTS=[(r,k,float(x)) for r,k,_,x in re.findall(r'"(\w+)": \["(\w+)", (-?[\d.]+), ([\d.]+)\]',table('static var VENTS'))]
DROPS=[(r,float(x),d) for r,x,_,d in re.findall(r'\["(\w+)", ([\d.]+), ([\d.]+), "(\w+)"\]',B[B.index('static var DROPS'):].split('\n')[0])]
RISERS=[(a,float(x),b,float(y)) for a,x,b,y in re.findall(r'\["(\w+)", ([\d.]+), "(\w+)", ([\d.]+)\]',table('static var RISERS'))]
RINGS={int(f):re.findall(r'"(\w+)"',l) for f,l in re.findall(r'(\d+): \[(.*?)\],',table('static var HALLS'))}
def duct_by(hall):
    if hall=='hallway': return 'duct_25'
    _,f,side=hall.split('_'); return 'duct_'+f+('' if side=='north' else '_'+side)
SCRIPTS={'level':'1','vent':'2','pixel_text':'3','duct_riser':'4'}
def make(floor,ring,i):
    hall=ring[i]; me=duct_by(hall); w=int(WIDTHS[me]); closed=len(ring)<4
    left=None if closed and i==0 else duct_by(ring[i-1]); right=None if closed and i==len(ring)-1 else duct_by(ring[(i+1)%len(ring)])
    side='north' if hall=='hallway' else hall.split('_')[2]
    r=np.random.default_rng(floor*10+i); R=np.zeros((H,w,3),np.uint8); R[:]=hx('08090b')
    def b(x0,y0,x1,y1,c): R[max(y0,0):max(y1,0),max(x0,0):max(x1,0)]=hx(c)
    tin='79818a' if floor>24 else '6f7a84' if floor==20 else '66737b' if floor==21 else '737c7b'
    t=lambda k: '%02x%02x%02x'%tuple(int(min(255,v*k)) for v in hx(tin))
    a,z=(0 if left else 30),(w if right else w-30)
    b(a,TOP-8,z,TOP,'191c22'); b(a,TOP-2,z,TOP,t(.5)); b(a,TOP,z,FT,t(.86)); b(a,TOP,z,TOP+5,t(.6)); b(a,FT-3,z,FT,t(.66))
    b(a,FT,z,LIP,t(1.0)); b(a,FT,z,FT+1,t(1.15)); b(a,LIP,z,LIP+3,t(1.25)); b(a,LIP+3,z,LIP+9,t(.45)); b(a,LIP+9,z,LIP+10,'191c22')
    for y in range(TOP+14,FT-4,14): b(a,y,z,y+1,t(.83))
    for x in range(82,w-40,104):
        b(x,TOP,x+5,FT,t(1.02)); b(x,TOP,x+1,FT,t(1.2)); b(x+5,TOP,x+6,FT,t(.55)); [b(x+2,y,x+4,y+2,t(.55)) for y in range(TOP+8,FT-4,16)]
        for y in range(FT,LIP):
            X=int(x-(y-FT)*.8)
            if X>=0: R[y,X:X+4]=hx(t(1.12)); R[y,X+4]=hx(t(.6))
    for _ in range(w//18):
        x,y=int(r.integers(40,w-70)),int(r.integers(FT+4,LIP-3)); b(x,y,x+int(r.integers(6,34)),y+1,t(.88 if r.random()<.6 else 1.1))
    for _ in range(w//160): x=int(r.integers(60,w-80)); [b(x+k,FT-3-h,x+k+1,FT,'3d434c') for k,h in enumerate(r.integers(0,4,int(r.integers(8,30))))]
    if not left: b(24,TOP-8,34,LIP+10,'23272e'); b(33,TOP,35,FT,t(.5))
    if not right: b(w-34,TOP-8,w-24,LIP+10,'23272e'); b(w-35,TOP,w-33,FT,t(.5))
    for end,dark in ((left,range(0,60)),(right,range(w-1,w-61,-1))): # the tin bends away into the dark, with a seam at the bend
        if not end: continue
        for k,x in enumerate(dark): R[TOP-8:LIP+10,x]=(R[TOP-8:LIP+10,x]*(.12+.88*(k/60)**.8)).astype(np.uint8)
        s=dark[34]; b(s,TOP,s+2,FT,t(.35)); b(s+2,TOP,s+3,FT,t(.95))
    def hole(x): # in the floor
        for y in range(FT+2,FT+20): k=int((y-FT)*.8); b(x-28-k,y,x+34-k,y+1,'08090b' if y>FT+5 else '23272e')
        for y in range(FT+1,FT+21): k=int((y-FT)*.8); R[y,x-30-k:x-28-k]=hx(t(1.25)); R[y,x+34-k:x+36-k]=hx(t(.6))
    def tube(x): # upright tin, open towards us, up to the next floor
        b(x-32,0,x+32,TOP+1,'191c22'); b(x-29,0,x+29,TOP+3,t(.62)); b(x-29,0,x-25,TOP+3,t(.95)); b(x+25,0,x+29,TOP+3,t(.4)); b(x-25,0,x-22,TOP+3,t(.45))
        for y in range(18,TOP-4,52): b(x-29,y,x+29,y+4,t(.8)); b(x-29,y+4,x+29,y+5,t(.35)); [b(X,y+1,X+2,y+3,t(.45)) for X in range(x-22,x+24,12)]
        for y in range(0,130): R[y,x-32:x+32]=(R[y,x-32:x+32]*(.06+.94*(y/130)**1.6)).astype(np.uint8)
        b(x-34,TOP-2,x-29,TOP+6,t(1.2)); b(x+29,TOP-2,x+34,TOP+6,t(.7))
    out=[]
    def node(n,type_,x=None,y=None,**p): out.append('\n[node name="%s" type="%s" parent="."]'%(n,type_)); (x is not None) and out.append('position = Vector2(%g, %g)'%(x,y)); [out.append('%s = %s'%(k,v)) for k,v in p.items()]
    q=lambda s:'"%s"'%s
    use=lambda n,script,x,y,**p: node(n,'Node2D',x,y,visibility_layer=1,script='ExtResource("%s")'%SCRIPTS[script],**p)
    node('Wall','Sprite2D',0,0,visibility_layer=1,texture='ExtResource("5")',centered='false')
    for end,called,x,sign in ((left,'Left',84,-1),(right,'Right',w-84,1)):
        if end:
            node('From'+called,'Marker2D',54 if end==left and sign<0 else w-54,316)
            name=(end.split('_')+['north'])[2][0].upper()
            use('Sign'+called,'pixel_text',x-6,TOP+10,text=q('- '+name if sign<0 else name+' -'),color='Color(0.62, 0.65, 0.66, 1)',pixel_size=1)
    for room,kind,x in VENTS:
        if room.startswith('stairs'): continue # Flats makes those
        if duct_by(HALL[room][1] if room in HALL else room)!=me: continue
        x=int(x); node('Grille_'+room,'Sprite2D',x-30,244,visibility_layer=1,texture='ExtResource("6")',centered='false')
        use('Number_'+room,'pixel_text',x+36,254,text=q({'machine_room':'M','laundry_23':'WA','storage_22_north':'S','storage_22_east':'S','laundry_22':'WA','maintenance_22':'M','maintenance_23':'M','mailroom_20':'MA','checkpoint_20':'PD'}.get(room,HALL[room][0] if room in HALL else 'H')),color='Color(0.788, 0.698, 0.478, 1)',pixel_size=1)
        use('Out_'+room,'vent',x,262,room=q(room),kind=q(kind),grille='NodePath("../Grille_%s")'%room,leads_to=q('res://scenes/%s.tscn'%room),arrive_at=q('VentHere'),label_at='Vector2(0, -30)'); node('To_'+room,'Marker2D',x,316)
    for room,x,d in DROPS:
        if d!=me: continue
        x=int(x); hole(x); use('Drop_'+room,'vent',x,304,room=q(room),kind=q('drop'),leads_to=q('res://scenes/%s.tscn'%room),arrive_at=q('ShaftHere'),label_at='Vector2(0, -46)',grab='Vector2(36, 14)'); node('Top_'+room,'Marker2D',x-44,316)
    for low,lx,up,ux in RISERS:
        if not low.startswith('duct') or me not in (low,up): continue
        here,x,other=(low,int(lx),up) if me==low else (up,int(ux),low)
        if me==low: tube(x)
        else: hole(x)
        use('Riser','duct_riser',x,276 if me==low else 304,**({'narrow':'true'} if low.startswith('duct_20') else {}),above='true' if me==up else 'false',shaft=q(low),leads_to=q('res://scenes/%s.tscn'%other),label_at='Vector2(0, -46)' if me==up else 'Vector2(0, -60)',grab='Vector2(36, 14)' if me==up else 'Vector2(30, 60)')
        node('AtRiser','Marker2D',x-(44 if me==up else 0),316)
    Image.fromarray(np.dstack([R,np.full((H,w),255,np.uint8)])).save(G+'art/wall_%s.png'%me)
    head=['[gd_scene format=3]\n']+['[ext_resource type="Script" path="res://scripts/%s.gd" id="%s"]'%x for x in SCRIPTS.items()]+['[ext_resource type="Texture2D" path="res://art/wall_%s.png" id="5"]'%me,'[ext_resource type="Texture2D" path="res://art/vent.png" id="6"]']
    head.append('\n[node name="%s" type="Node2D"]\nvisibility_layer = 15\nscript = ExtResource("1")\nplace_name = "Vents, %s side"\nfloor_number = %d\nwidth = %.1f\nwalk_from = %.1f\nwalk_to = %.1f\nwindow_top = 139.0\nceiling = %.1f\ncity_y = 128.0\ngloom = 0.015\nreflection = 0.35\nhaze = 0.7\nlamps_work_by_day = true\npower = true\nlow = true'%(''.join(p.title() for p in me.split('_')),side,floor,w,52 if not left else 40,w-52 if not right else w-40,TOP))
    if left: head.append('left_to = "res://scenes/%s.tscn"'%left)
    if right: head.append('right_to = "res://scenes/%s.tscn"'%right)
    open(G+'scenes/%s.tscn'%me,'w').write('\n'.join(head+out)+'\n')
ONLY=[int(f) for f in sys.argv[2:]] # floors
for f,ring in RINGS.items(): [make(f,ring,i) for i in range(len(ring)) if not ONLY or f in ONLY]
