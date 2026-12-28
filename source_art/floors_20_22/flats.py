import os,sys; HERE=globals().get('HERE') or os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
# The flats of everybody with a career (scripts/careers.gd), one scene each, and flat_table.gd: what is where in them.
# A flat is written from left to right: F keeps the spot where the next thing goes, counts stashes, lamps and switches.
# Usage: careers_flats.py [id ...]; without ids all of them. Needs rooms.py. Doors, outlets and closets are done here too.
import sys,json,re,os; ONLY=sys.argv[1:]
exec(open(HERE+'rooms.py').read())
KNOWN=set(re.findall(r'^\t"(\w+)": \{name',open(G+'scripts/item.gd').read(),re.M))
I=lambda *a:list(a)
HALL='hallway'; TABLE={}; BUILT=[]
def check(ids): [(_ for _ in ()).throw(AssertionError(i)) for i in ids if i.split(':')[0] not in KNOWN]; return list(ids)
class F:
    def __init__(s,id,wall,seed,ground='wood',gloom=.03):
        s.id,s.wall,s.seed,s.ground,s.gloom=id,wall,seed,ground,gloom; s.x=46; s.P=[]; s.paints=[]; s.now=None; s.n=0; s.gear=[]; s.kit_=[]; s.lamp=0; s.room0=46; s.tone=(WARM,.95); s.enter=None; s.last=(46,20,250,50); s.f=dict(vent=0.0,closet=[],shaft=0.0,escape=0.0,hole=0,idst='')
        s.closet_holds=[]
    def go(s,d): s.x+=d; return s
    def paint(s,kind,*c): s.now=(kind,s.x-6 if s.x>46 else 40,c); return s
    def light(s,c=WARM,e=.95): s.tone=(c,e); return s
    def put(s,k,gap=6,**o):
        w,h=size(k); f=o.get('foot',300); y=o.get('y',f-h); s.P.append((k,s.x,o)); s.last=(s.x,w,y,h); s.x+=w+gap; return s
    def on(s,k,dx=0,y=160,**o): s.P.append((k,s.last[0]+dx,dict(y=y,**o))); return s # hangs above the last one
    def hang(s,k,y=160,gap=8): w,h=size(k); s.P.append((k,s.x,{'y':y})); s.last=(s.x,w,y,h); s.x+=w+gap; return s
    def add(s,k,*a,dx=0): s.P.append((k,s.x+dx,*a)); return s
    def st(s,what,*holds,own=(),kit=(),y=None,id=False,dx=0,reach=None):
        s.n+=1; x,w,t,h=s.last; me='Stash%d'%s.n; s.P.append(('stash',x+w//2+dx,{'what':what,'holds':check(holds),'y':y or max(196,min(274,t+h//2)),'grab':V(max(16,min(w//2-2,44)),max(16,min(h//2-2,44))),'reach':float(reach or max(18,min(34,w//2)))}))
        s.gear+=[[me,i] for i in check(own)]; s.kit_+=[[me,i] for i in check(kit)]
        if id: s.f['idst']=me
        return s
    def look(s,verb,*lines,dx=0,y=None): x,w,t,h=s.last; s.P.append(('look',x+w//2+dx,{'verb':verb,'lines':list(lines),'y':y or max(180,t+h//2),'reach':18.0,'grab':V(max(12,min(w//2-2,40)),max(12,min(h//2-2,36)))})); return s
    def note(s,title,text,dx=0,y=190): s.P.append(('note',s.last[0]+s.last[1]//2+dx,{'y':y,'title':title,'text':text})); return s
    def laptop(s,mails=(),files=(),dx=0,**o): s.P.append(('laptop',s.last[0]+s.last[1]//2+dx,dict(owner_name=NAMES[s.id],mails=list(mails),files=list(files),**o))); return s
    def bed(s,k,gap=8,**o): w,h=size(k); s.P.append(('bed',s.x,dict(k=k,**o))); s.last=(s.x,w,o.get('foot',302)-h,h); s.x+=w+gap; return s
    def tv(s,k='tv_wall',gap=8): w,h=size(k); s.P.append(('tv',s.x,{'k':k})); s.last=(s.x,w,300-h,h); s.x+=w+gap; return s
    def radio(s,dx,foot): s.P.append(('radio',s.last[0]+dx,{'foot':foot})); return s
    def kitchen(s,k,up=(),low=(),own=(),gap=8,micro=None):
        w=size('kitchen_'+k)[0]
        if k=='small': s.P+=[('kitchen_small',s.x),('tap',s.x+65,{'y':225})]; s.last=(s.x,w,167,133); s.st('cabinets',*up,*low,own=own,y=190,dx=-31); s.x+=w+gap; return s
        s.P.append(('kitchen',s.x,dict(k=k,up=check(up),low=check(low),**({'micro':micro} if micro else {})))); s.n+=2; s.gear+=[['Stash%d'%s.n,i] for i in check(own)]; s.last=(s.x,w,140,160); s.x+=w+gap; return s
    def fridge(s,*holds,own=(),lux=False,gap=10): s.P.append(('fridge',s.x+(39 if lux else 28),{'holds':check(holds),'lux':lux})); s.gear+=[['InFridge',i] for i in own]; s.x+=(78 if lux else 56)+gap; return s
    def window(s,escape=False,shut=True,gap=0): s.P.append(('window',s.x+6,{'shut':shut})); s.f['escape']=s.f['escape'] or s.x+60.0; s.x+=gap; return s
    def balcony(s,up=False): s.P.append(('balcony',s.x+8,{'up':up,'pins':0})); s.x+=132; return s
    def vent(s,y=240): s.f['vent']=float(s.x+34); s.P.append(('vent',s.x+34,{'y':y})); s.x+=72 if y>150 else 0; return s
    def hole(s): s.P.append(('weak_wall',s.x+44,dict(leads_to='apt_2502',arrive_at='WallHole',twin_place='apt_2502',twin_name='WallHole',reach=64.0))); s.f['hole']=1; s.x+=88; return s
    def shaft(s,dx=0): s.f['shaft']=float(s.x+dx); return s
    def start(s,dx=0): s.P.append(('spot',s.x+dx,'StartHere')); return s
    def closet(s,*holds,own=(),kit=()): s.P.append(('closet',s.x+2)); s.f['closet']=[s.x+54.0,0]; s.closet_holds=check(holds); s.gear+=[['InCloset1',i] for i in own]; s.kit_+=[['InCloset1',i] for i in kit]; s.x+=112; return s
    def front(s,**o): s.P.append(('front',s.x+6,dict(at='OutsideMyDoor',to='hallway',**o))); s.f['door']=s.x+35.0; s.enter=s.x+35; s.x+=74; return s
    def close_room(s): # its lamps, evenly, and a switch by the way in
        a,b=s.room0,s.x; many=max(1,round((b-a)/400)); mine=[]
        for i in range(many):
            s.lamp+=1; mine.append(s.lamp); x=int(a+(b-a)*(i+.5)/many)
            if s.f['shaft'] and abs(x-s.f['shaft'])<60: x+=66 if x>=s.f['shaft'] else -66
            s.P.append(('lamp',x,{'n':s.lamp,'c':s.tone[0],'e':s.tone[1]}))
        s.P.append(('switch',(s.enter if s.enter and a<=s.enter<=b else (b-20 if b<700 else a+20)),{'lamps':mine}))
        if s.now: s.paints.append((s.now[0],s.now[1],s.x,*s.now[2]))
        s.now=None
    def split(s,**o): s.close_room(); s.P.append(('split',s.x,o)); s.x+=22; s.room0=s.x; s.tone=(WARM,.95); return s
    def bath(s,c,tub,wash='sink',own=(),holds=('disinfectant',),what='cabinet',extra=()):
        a=s.x; s.light(COLD,.9); w=size(tub)[0]; s.P.append((tub,s.x,{'y':300-size(tub)[1]+(4 if tub!='shower' else 0)})); s.last=(s.x,w,150,150)
        if tub=='tub_curtain': s.st('shower curtain','curtain',y=220,dx=-26)
        s.x+=w+6; s.add('use_toilet'); s.x+=44; W=118 if wash=='vanity_lux' else 72 if wash=='sink' else 55; s.P.append(('wash',s.x,{'k':wash})); s.x+=W+4; s.put('bath_cabinet',foot=296).st(what,*holds,own=own,y=240)
        for e in extra: s.put(e)
        s.now=('bath',a-6 if a>46 else 40,(c,)); return s
    def done(s):
        s.close_room(); s.x+=2; W=s.x+44; s.paints[-1]=(s.paints[-1][0],s.paints[-1][1],W-40,*s.paints[-1][3:]) if s.paints and s.paints[-1][2]==s.x-2 else s.paints[-1] if s.paints else None
        name='flat_'+s.id; VENTS[name]=('tight',s.f['vent'],0.0); assert s.f['vent'] and s.f['door'] and s.f['shaft'] and s.f['escape'] and s.f['idst'],(s.id,s.f)
        kinds={'plaster':lambda p:('plaster',p[1],p[2],p[3]),'paper':lambda p:('paper',p[1],p[2],*p[3:]),'panel':lambda p:('panel',p[1],p[2]),'steel':lambda p:('steel',p[1],p[2]),'bath':lambda p:('bath',p[1],p[2],p[3]),'concrete':lambda p:('concrete',0,*p[3:])}
        paints=sorted([kinds[p[0]](p) for p in s.paints if p],key=lambda p:p[0]!='concrete')
        room(name,'Apartment',25,W,'hallway',s.wall,paints+s.P,s.seed,s.ground,s.gloom)
        TABLE[name]=dict(width=float(W),door=s.f['door'],vent=s.f['vent'],closet=s.f['closet'],shaft=s.f['shaft'],escape=s.f['escape'],hole=float(s.f['hole']),id=s.f['idst'],gear=s.gear,kit=s.kit_); BUILT.append((name,s.closet_holds)); print(name,W,s.n,'stashes')
NAMES={}
exec(open(HERE+'neighbours.py').read())
# --- closets, as in closets.py
ROOMY=('flat_retired','flat_pilot','flat_chef')
TOP=150; memo={}
KIND={'small':(282,3),'medium':(352,4),'large':(442,5)}
def wealth(b): return 'large' if b.startswith('apt_26') else 'medium' if b in('apt_2404','apt_2507','apt_2401') else 'small'
def rack(n,clothes,w=78,h=112):
    i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); R_=lambda x,y,X,Y,c: d.rectangle([x,y,X-1,Y-1],fill='#'+c)
    R_(2,6,6,h,'6a4e3b'); R_(w-6,6,w-2,h,'5b4334'); R_(2,6,3,h,'7d5f49'); R_(0,4,w,8,'7a5c46'); R_(0,4,w,5,'94735a'); R_(0,h-3,12,h,'4b3629'); R_(w-12,h-3,w,h,'4b3629'); R_(6,h-22,w-6,h-19,'5b4334')
    x=9
    for c,cw,ch in clothes:
        k=tuple(int(c[j:j+2],16) for j in(0,2,4)); dk='%02x%02x%02x'%tuple(int(v*.8) for v in k); lt='%02x%02x%02x'%tuple(min(255,int(v*1.12)) for v in k)
        R_(x+cw//2,7,x+cw//2+1,12,'9aa0a4'); R_(x+2,11,x+cw-2,13,c); R_(x,13,x+cw,13+ch,c); R_(x,13,x+1,13+ch,lt); R_(x+cw-3,13,x+cw,13+ch,dk); R_(x+cw//2,18,x+cw//2+1,10+ch,dk); x+=cw+1
    i.save(O+n+'.png')
from PIL import ImageDraw
0 and rack('clothes_rack',[('4b5a6e',14,58),('6b6248',11,70),('7d4a43',12,46),('5a626b',14,66)]); 0 and rack('clothes_rack_fine',[('39424f',14,72),('7a6a55',13,64),('8d8f92',11,54),('4a3a45',14,76)])

memo={}
def closet_of(b,holds):
    f=b+'.tscn'
    p=G+'scenes/'+f; t=open(p).read(); parts=re.split(r'(?=^\[node )',t,flags=re.M)
    me=next((q for q in parts if re.match(r'\[node name="Closet1?"',q)),None)
    name=re.match(r'\[node name="(\w+)"',me)[1]; x=float(re.search(r'position = Vector2\(([\d.]+)',me)[1])
    st=next((q for q in parts if q.startswith(f'[node name="In{name}"')),None)
    if st: m=re.search(r'holds = PackedStringArray\((.*)\)',st); memo[b]=re.findall(r'"([^"]+)"',m[1]) if m else []
    new=re.sub(r'^(stash|peek) = .*\n','',me,flags=re.M)
    if 'leads_to' not in new: new=new.rstrip('\n')+f'\nleads_to = "res://scenes/{b}_closet.tscn"\n\n'
    parts=[new if q is me else q for q in parts if q is not st and not q.startswith(f'[node name="{name}Peek"')]
    open(p,'w').write(''.join(parts))
    # the room itself
    k='medium' if b in ROOMY else 'small'; inner,sheets=KIND[k]; W_=inner+80; seed=sum(map(ord,b)); c={'small':'7b7468','medium':'777d80','large':'86807a'}[k]
    w=Room(W_,c,seed,'oak' if k=='large' else 'wood'); s=Scene(); nm=b.replace('_','')+'Closet'
    if k!='small':
        for X in range(40,W_-40,9): w.box(X,TOP,X+1,284,w.tone(c,.88))
    w.box(0,0,W_,TOP,'08090b'); w.box(38,TOP-5,W_-38,TOP,'2f343c'); w.box(40,TOP,W_-40,TOP+3,w.tone(c,1.14)); w.box(0,TOP-5,37,H,'08090b'); w.box(W_-37,TOP-5,W_,H,'08090b')
    w.box(46,146+4,97,FT,'191c22'); shelf=(118,W_-48); w.shelfboard(shelf[0],shelf[1]-shelf[0],176)
    r=np.random.default_rng(seed); X=shelf[0]+6
    for bw,bh,bc in((24,10,'4d5a66'),(30,8,'6a4a3a'),(18,12,'7b6a4f'),(26,9,'56604f'),(22,11,'6b5560'),(28,8,'4d5a66')):
        if X+bw>shelf[1]-6: break
        w.box(X,176-bh,X+bw,176,bc); w.box(X,176-bh,X+bw,177-bh,w.tone(bc,1.2)); X+=bw+int(r.integers(3,12))
    s.node(nm,'Node2D',None,visibility_layer=15,script=s.G('level'),place_name='Closet',floor_number=int(b[4:6]) if b.startswith('apt') else 25,start=W_/2-320.0,width=W_/2+320.0,walk_from=60.0,walk_to=float(W_-60),window_top=139.0,ceiling=float(TOP),city_y=128.0,gloom=.02,reflection=.5,lamps_work_by_day=True,power=True,section=path(b))
    s.spr('Wall','wall_'+b+'_closet',-400,0); s.spr('ExitDoor','closet_door',48,140)
    s.use('Exit','closet_exit',72,216,where='Step out',leads_to=path(b),arrive_at=name,grab=V(24,74),label_at=V(0,-84),reach=26.0)
    s.spot('Inside',76)
    s.use('Walls','padded_wall',W_/2+22,206,room=b+'_closet',most=sheets,wide=float(W_-80-60),reach=20.0,label_at=V(0,-40),grab=V((W_-140)//2,40))
    art='clothes_rack_fine' if k=='large' else 'clothes_rack'; items=holds; racks=[W_-40-84] if k!='large' else [W_-40-84,W_-40-170]
    for i,rx in enumerate(racks): s.spr(f'Rack{i+1}',art,rx,300-112); s.use(f'InCloset{i+1}','stash',rx+39,250,what='clothes rack',holds=items[i::len(racks)],reach=32.0,label_at=V(0,-50),grab=V(34,44))
    s.scr('Lamp1Case',W_//2-3,TOP,6,5,'2f343c'); s.node('Lamp1Shine','ColorRect','.',visibility_layer=5,offset_left=W_/2-3,offset_top=TOP+5.0,offset_right=W_/2+3,offset_bottom=TOP+9.0,color=WARM)
    s.light('Lamp1',W_/2,TOP+8,color=WARM,energy=.6,shine=N('Lamp1Shine'),reach=220.0,spread=1.5,switched_on=False)
    s.use('Outlet1','outlet',124,275)
    s.use('Switch1','light_switch',112,212,what='light',lights=Raw('Array[NodePath]([NodePath("../Lamp1")])'),reach=22.0,label_at=V(0,-14),grab=V(8,12))
    w.R=np.concatenate([np.full((H,400,3),hx('08090b'),np.uint8),w.R,np.full((H,400,3),hx('08090b'),np.uint8)],1); w.w=W_+800; w.save('wall_'+b+'_closet'); s.save(b+'_closet')
    return float(W_)
if __name__=='__main__':
    for id_,make in FLATS.items():
        if ONLY and id_ not in ONLY: continue
        make()
    names=[b for b,_ in BUILT]
    # doors swing to the free side, laptops stand on what is under them
    src=open(HERE+'doors.py').read().replace("glob.glob(G+'scenes/apt_*.tscn')",'['+','.join(f"G+'scenes/{b}.tscn'" for b in names)+']'); src=src.replace('WIDE=58;',"TOPS['desk_student']=37.0; WIDE=58;",1); exec(compile(src,'doors','exec'),{'__name__':'__main__','HERE':HERE})
    for b,holds in BUILT:
        if TABLE[b]['closet']: TABLE[b]['closet'][1]=closet_of(b,holds)
    src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and",'for f in ['+','.join(f"G+'scenes/{b}.tscn'" for b in names)+"] if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
    def gd(v): return json.dumps(v) if not isinstance(v,dict) else '{'+', '.join(f'{k} = {json.dumps(x)}' for k,x in v.items())+'}'
    path=G+'scripts/flat_table.gd'; old=open(path).read() # only their own lines
    for k in FLATS:
        if 'flat_'+k in TABLE:
            line=f'\t"flat_{k}": {gd(TABLE["flat_"+k])},'; at=re.search(rf'^\t"flat_{k}": .*$',old,re.M)
            old=old.replace(at[0],line) if at else old.rstrip().removesuffix('}')+line+'\n}\n'
    open(path,'w').write(old)
