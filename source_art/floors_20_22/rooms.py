import os,sys; HERE=globals().get('HERE') or os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
# Draws the apartments, stairwells and the machine room and writes their scenes. Needs halls.py. What stands in them is in flats.py.
exec(open(HERE+'halls.py').read().split("if __name__=='__main__'")[0])
CR=112
class Room:
    """box(), save() and the floor of Wall, for a flat with outer walls."""
    def __init__(s,w,wall,seed,floor='wood'):
        s.w=w; s.rng=np.random.default_rng(seed); s.holes=[]; s.R=np.zeros((H,w,3),np.uint8); s.R[:]=hx('08090b'); b=s.box; s.wall=wall
        b(0,60,w,CR,'191c22'); s.speck(0,60,w,CR,'23272e',.05); b(0,CR-6,w,CR,'2f343c'); b(0,72,w,77,'3d434c'); b(0,72,w,73,'4e555f'); b(0,84,w,87,'47342a')
        for x in range(60,w,150): b(x,69,x+5,80,'4e555f')
        b(0,FB,w,FB+3,'3d434c'); b(0,FB+3,w,FB+26,'23272e'); s.speck(0,FB+3,w,FB+26,'191c22',.07)
        s.plaster(40,w-40,wall); s.boards(40,w-40,floor=='oak') if floor in('wood','oak') else s.tiles(40,w-40,floor)
        for a,c in((0,40),(w-40,w)): b(a,60,c,FB+26,'191c22'); s.speck(a,60,c,FB+26,'23272e',.06); b(c-3 if a==0 else a,CR,c if a==0 else a+3,FB,'3d434c')
    def box(s,x0,y0,x1,y1,c): s.R[max(y0,0):y1,max(x0,0):x1]=hx(c)
    def speck(s,x0,y0,x1,y1,c,p): m=s.rng.random((y1-y0,x1-x0))<p; s.R[y0:y1,x0:x1][m]=hx(c)
    def tone(s,c,k): return '%02x%02x%02x'%tuple(int(min(255,v*k)) for v in hx(c))
    def plaster(s,x0,x1,c):
        s.box(x0,CR,x1,FT,c); s.speck(x0,CR,x1,FT,s.tone(c,.95),.03); s.box(x0,CR,x1,CR+4,s.tone(c,1.14)); s.box(x0,284,x1,290,'23272e'); s.box(x0,290,x1,292,'101216')
    def paper(s,x0,x1,c,step=14): # striped wallpaper
        for x in range(x0,x1,step): s.box(x,CR+4,min(x+step//2,x1),284,c)
        for x in range(x0,x1,step): s.box(x,CR+4,x+1,284,s.tone(c,.86))
    def boards(s,x0,x1,oak=False):
        for y,yy in((FT,304),(304,320),(320,FB)):
            s.box(x0,y,x1,yy,'6c5444')
            for x in range(x0+(y*37)%70,x1,92): w=int(s.rng.integers(30,90)); s.box(x+1,y,min(x+w,x1),yy,'62493b'); s.box(x,y,x+1,yy,'402f27')
            s.box(x0,y,x1,y+1,'46352b')
        if oak:
            for a,b_ in(('6c5444','877564'),('62493b','7d6c5c'),('402f27','5c4e42'),('46352b','64564a')): q=s.R[FT:FB,x0:x1]; q[(q==hx(a)).all(2)]=hx(b_)
    def panel(s,x0,x1): # walnut slats up to the ceiling
        s.box(x0,CR+4,x1,284,'5d4032')
        for x in range(x0,x1,8): s.box(x,CR+4,x+2,284,'3a2820'); s.box(x+2,CR+4,x+3,284,'74523f')
    def tiles(s,x0,x1,c):
        s.box(x0,FT,x1,FB,c)
        for x in range(x0-40,x1+60,30):
            for y in range(FT,FB):
                X=int(x-(y-FT)*.8)
                if x0<=X<x1: s.R[y,X]=hx(s.tone(c,.7))
        for y in(FT+12,FT+28): s.box(x0,y,x1,y+1,s.tone(c,.78))
    def bath(s,x0,x1,c='2f5a60'):
        s.box(x0,CR,x1,FT,'9ea4a8')
        for y in range(CR,292,10):
            s.box(x0,y,x1,y+1,'838a91')
            for x in range(x0+(y//10%2)*8,x1,16): s.box(x,y,x+1,y+10,'838a91')
        s.box(x0,232,x1,284,c); d=s.tone(c,.78)
        for y in range(232,284,10):
            s.box(x0,y,x1,y+1,d)
            for x in range(x0+(y//10%2)*8,x1,16): s.box(x,y,x+1,min(y+10,284),d)
        s.box(x0,230,x1,232,'d6d5cf'); s.box(x0,284,x1,292,'4e555f'); s.tiles(x0,x1,'79818a')
    def split(s,x): # inner wall with a doorway; the door itself is a SideDoor
        s.box(x,CR,x+12,148,'23272e'); s.box(x,146,x+12,148,'4e555f'); s.box(x,148,x+12,FT,'3d434c'); s.box(x+2,148,x+10,FT,'2f343c'); s.box(x,FT,x+12,FB,'4e555f'); s.box(x,FT,x+12,FT+1,'2f343c')
    def frame(s,x): s.box(x-5,142,x+63,292,'191c22')
    def window(s,x): s.box(x-4,136,x+111,232,'191c22'); s.box(x-8,232,x+115,236,'bdbfbd'); s.holes+=[(x,x+52),(x+55,x+107)]
    def balcony(s,x): # the opening of a balcony door
        s.box(x-5,135,x+115,292,'23272e'); s.box(x-5,135,x+115,137,'4e555f'); s.box(x-6,290,x+116,293,'8d9396'); s.glass=getattr(s,'glass',[])+[(x,x+110)]
    def shelfboard(s,x,w,y): s.box(x,y,x+w,y+3,'5b4334'); s.box(x,y,x+w,y+1,'7a5c46'); s.box(x+4,y+3,x+6,y+9,'2f343c'); s.box(x+w-6,y+3,x+w-4,y+9,'2f343c')
    def concrete(s,c='6d7274'):
        s.box(40,CR,s.w-40,FT,c); s.speck(40,CR,s.w-40,FT,s.tone(c,.93),.05)
        for x in range(40+97,s.w-40,97): s.box(x,CR,x+1,288,s.tone(c,.8))
        for y in(168,226): s.box(40,y,s.w-40,y+1,s.tone(c,.86))
        s.box(40,288,s.w-40,FT,'2a2d31')
    def save(s,n):
        a=np.dstack([s.R,np.full((H,s.w),255,np.uint8)])
        for x0,x1 in s.holes: a[139:229,x0:x1]=0
        for x0,x1 in getattr(s,'glass',[]): a[140:289,x0:x1]=0
        Image.fromarray(a).save(O+n+'.png')

WARM,COLD=Raw('Color(1, 0.78, 0.5, 1)'),Raw('Color(0.86, 0.97, 1, 1)')
FRONT=FRONT+('police_barrier','bed_red','bed_metal','bunk_bed','steel_bunk','laundry_basket','nest','toy_corner','mattress','double_bed','bed','sleeping_bag','boxes_front','laundry_rack','king_bed')
def room(name,title,floor,width,hall_name,wall,parts,seed=1,ground='wood',gloom=.03,power=True,**more):
    w=Room(width,wall,seed,ground); s=Scene(); n={}
    s.node(title.replace(' ',''),'Node2D',None,visibility_layer=15,script=s.G('level'),place_name=title,floor_number=floor,width=float(width),walk_from=66.0,walk_to=float(width-66),window_top=139.0,ceiling=112.0,city_y=128.0,
        gloom=gloom,reflection=.7,lamps_work_by_day=True,power=power,section=path(more.pop('section',hall_name)),**more)
    s.spr('Wall','wall_'+name,0,0)
    def nm(k): n[k]=n.get(k,0)+1; return f'{k}{n[k]}'
    lamps=0; DOORS[name]=(float(width),None); s.rnd=np.random.default_rng(seed*11); PILES={'rubbish':6,'trash':3,'papers':3,'empty_bottles':3}; walls=[40]+[p[1] for p in parts if p[0] in('split','gapwall')]+[width-40]; door_x=[p[1]+29 for p in parts if p[0]=='front']
    for kind,x,*a in parts:
        o=a[0] if a else {}
        if kind=='paper': w.paper(x,*a)
        elif kind=='plaster': w.plaster(x,*a)
        elif kind=='ghost': y,gw,gh=o; c='%02x%02x%02x'%tuple(int(v) for v in w.R[min(y+4,280),x+3]); w.box(x,y,x+gw,min(y+gh,284),w.tone(w.wall,1.13)); w.box(x,y,x+gw,y+1,w.tone(w.wall,1.2)); w.box(x+gw//2,y-5,x+gw//2+2,y-3,'3a3b36')
        elif kind=='panel': w.panel(x,*a)
        elif kind=='steel':
            w.box(x,CR,a[0],FT,'565f6a'); [w.box(i,CR,i+1,FT,'3d434c') or w.box(i+1,CR,i+2,FT,'6b747e') for i in range(x+34,a[0],46)]; w.box(x,CR+60,a[0],CR+61,'3d434c')
        elif kind=='concrete': w.concrete(*([o] if o else []))
        elif kind=='bath': w.bath(x,*a)
        elif kind=='gapwall': w.split(x)
        elif kind=='balcony':
            w.balcony(x); s.spr('BalconyRail','balcony_rail',x,140); s.node('BalconyGlass','Node2D','.',script=s.G('window_light'),panes=Raw(f'PackedVector2Array({x}, {x+54}, {x+56}, {x+110})'))
            s.use('BalconyBlinds','window_blinds',x+55,140,window=N('BalconyGlass'),reach=0.0,glass_top=140.0,glass_bottom=288.0,raised=o.get('up',False))
            s.use('BalconyDoor','balcony_door',x+55,290,pins=o.get('pins',3 if floor==24 else 0),mark_at=V(0,-90),blinds=N('BalconyBlinds'),reach=40.0,label_at=V(0,-160),grab=V(60,80))
        elif kind=='kitchen':
            k=o['k']; tap,stove,up,top,spout=KITCHENS[k]; hh=size('kitchen_'+k)[1]; y=o.get('foot',300)-hh; s.spr(nm('Kitchen'),'kitchen_'+k,x,y)
            s.use(nm('Tap'),'faucet',x+tap,y+spout,falls_from=V(6,0),falls=float(top-spout),counter_y=float(y+top),reach=22.0,label_at=V(0,-60),grab=V(20,24))
            s.use(nm('Stash'),'stash',x+up,y+30,what='wall cabinets',holds=o.get('up',[]),reach=34.0,label_at=V(0,-22),grab=V(44,28)); s.use(nm('Stash'),'stash',x+up,y+hh-34,what='kitchen cabinets',holds=o.get('low',[]),reach=34.0,label_at=V(0,-12),grab=V(40,26))
            if has('stove') and stove: s.light(nm('StoveGlow'),x+stove,y+top-6,kind=1,color=Raw('Color(1, 0.5, 0.2, 1)'),energy=.6,reach=26.0,switched_on=False); s.use(nm('Stove'),'stove',x+stove,y+top-1,own_look=False,light=N(f"StoveGlow{n['Stove']}"),reach=24.0,label_at=V(0,-50),grab=V(26,22))
            if 'micro' in o:
                s.spr(nm('MicrowaveBox'),'microwave',x+o['micro'],y+top-26)
                s.light(nm('MicroGlow'),x+o['micro']+14,y+top-12,kind=1,color=Raw('Color(1, 0.85, 0.5, 1)'),energy=.7,reach=22.0,switched_on=False); s.use(nm('Microwave'),'microwave',x+o['micro']+19,y+top-13,own_look=False,light=N(f"MicroGlow{n['Microwave']}"),reach=20.0,label_at=V(0,-40),grab=V(20,14))
        elif kind=='use_toilet': s.spr(nm('Toilet'),'toilet',x,228); s.use(nm('UseToilet'),'toilet',x+18,234,reach=20.0,label_at=V(0,-70),mark_at=V(0,30),grab=V(20,38))
        elif kind=='wash':
            if o.get('k')=='vanity_lux': s.spr(nm('Vanity'),'vanity_lux',x,154); tx,ty,cy=x+42,230,238
            elif o.get('k')=='vanity': s.spr(nm('Vanity'),'vanity',x,162); tx,ty,cy=x+22,226,238
            else: s.spr(nm('Sink'),'sink',x,228); s.spr(nm('Mirror'),'mirror',x+5,150); tx,ty,cy=x+45,245,250
            s.use(nm('Tap'),'faucet',tx,ty,falls_from=V(6,0),falls=float(cy-ty),counter_y=float(cy),reach=22.0,label_at=V(0,-91),grab=V(26,24))
            if 'lines' not in o: s.use(nm('LookMirror'),'mirror',tx,190,own_look=False,reach=18.0,label_at=V(0,-50),grab=V(26,28))
            else: s.use(nm('LookMirror'),'look_at',tx,190,verb='Look in the mirror',lines=o.get('lines',['Still me.','I look like I have not slept for a week.']),reach=18.0,label_at=V(0,-50),grab=V(26,28))
        elif kind=='washing':
            s.spr(nm('Washer'),'washer',x,209)
            if has('washing_machine'): s.use(nm('WashingMachine'),'washing_machine',x+33,262,own_look=False,reach=24.0,label_at=V(0,-60),grab=V(28,30))
        elif kind=='bed':
            k=o['k']; tw,th=size(k); s.spr(nm('Bed'),k,x,o.get('foot',302)-th,3); s.use(nm('Sleep'),'bed',x+tw//2,270,quality=QUALITY[k],reach=o.get('reach',46.0),label_at=V(0,-46),grab=V(60,30),**o.get('more',{}))
        elif kind=='tv':
            k=o.get('k','tv_wall'); tw,th=size(k); y=300-th; cx,cy,sw,sh=TVS[k]; d=nm('Television'); s.spr(d+'Set',k,x,y); s.light(d+'Glow',x+cx,y+cy,kind=1,color=Raw('Color(0.3, 0.42, 0.52, 1)'),energy=.75,reach=52.0,switched_on=False)
            s.use(d,'television',x+cx,y+cy,light=N(d+'Glow'),screen=Raw(f'Rect2({-sw//2}, {-sh//2}, {sw}, {sh})'),has_case=False,reach=26.0,label_at=V(0,-24),grab=V(sw//2+2,sh//2+2))
        elif kind in('radio','books'):
            tw,th=size(kind); y=o.get('foot',300)-th; s.spr(nm(kind.title()+'Pic'),kind,x,y)
            if has(kind): s.use(nm(kind.title()),kind,x+tw//2,y+th//2,own_look=False,reach=22.0,label_at=V(0,-30),grab=V(tw//2+2,th//2+2),**o.get('more',{}))
        elif kind=='split':
            w.split(x); o=dict(o); s.use(nm('InnerDoor') if 'script' not in o else 'Bunker',o.pop('script','side_door'),x,0,mark_at=V(6,200),reach=46.0,label_at=V(6,140),**(o if o and LOCKS else {}))
        elif kind=='front': # the way out
            DOORS[name]=(float(width),x+29.0); w.frame(x); s.spr('FrontDoor',o.get('look','door'),x,145); s.spr('Pile','chair_wedge',x+10,226) if o.get('script')=='wedged_door' else None; s.use('ToHallway',o.get('script','room_door') if has(o.get('script','room_door')) else 'room_door',x+29,200,where=o.get('where','Leave'),leads_to=path(o.get('to',hall_name)),arrive_at=o['at'],label_at=V(0,-48),**({'pile':N('Pile')} if o.get('script')=='wedged_door' else {})); s.spot('WayIn',x+29)
            if has('barricade') and o.get('nail',True): s.node('Barricade','Node2D','ToHallway',visibility_layer=1,position=V(0,17),script=s.G('barricade'))
        elif kind=='window':
            w.window(x); d=nm('Window'); s.node(d,'Node2D','.',script=s.G('window_light'),panes=Raw(f'PackedVector2Array({x}, {x+52}, {x+55}, {x+107})'),open=0.0 if o.get('shut',True) else 1.0)
            s.use(nm('Blinds'),'window_blinds',x+54,150,window=N(d),reach=30.0,label_at=V(0,-6),mark_at=V(0,18),grab_at=V(0,17),grab=V(57,48))
        elif kind=='open_window': # one without blinds
            w.window(x); s.node(nm('Window'),'Node2D','.',script=s.G('window_light'),panes=Raw(f'PackedVector2Array({x}, {x+52}, {x+55}, {x+107})'),open=1.0)
        elif kind=='escape': # a window with the fire escape behind it, and no blinds
            w.window(x); d=nm('Window'); s.node(d,'Node2D','.',script=s.G('window_light'),panes=Raw(f'PackedVector2Array({x}, {x+52}, {x+55}, {x+107})'),open=1.0); s.spr('EscapeRail','escape_rail',x,139); WIN[name]=x+54.0
            s.use('ClimbOut','escape_window',x+54,190,where='Climb out onto the fire escape',leads_to=path(o['to']),arrive_at='FromInside',grab=V(56,48),label_at=V(0,-40),mark_at=V(0,30)); s.spot('FromEscape',x+54)
        elif kind=='lamp':
            lamps+=1; d=f"Lamp{o.get('n',lamps)}"; c=o.get('c',WARM); s.scr(d+'Case',x-14,112,28,3,'2f343c'); s.node(d+'Shine','ColorRect','.',visibility_layer=5,offset_left=x-11.0,offset_top=115.0,offset_right=x+11.0,offset_bottom=118.0,color=c)
            s.light(d,x,117,color=c,energy=o.get('e',.95),shine=N(d+'Shine'),reach=o.get('r',380.0),spread=1.4,flicker=o.get('f',0.0),switched_on=o.get('on',False))
        elif kind in PILES: (s.spr(nm('BinPic'),'bin',x,240),s.use(nm('Bin'),'bin',x+17,270,reach=22.0,label_at=V(0,-50))) if kind=='trash' else None; s.litter(x-30,x+size(kind)[0]+50,s.some(PILES[kind]))
        elif kind=='bin': s.spr(nm('BinPic'),'bin',x,240); s.use(nm('Bin'),'bin',x+17,270,reach=22.0,label_at=V(0,-50))
        elif kind=='switch': s.later.append((nm('Switch'),x,dict(what=o.get('what','lights'),lights=Raw('Array[NodePath]([%s])'%', '.join(f'NodePath("../Lamp{i}")' for i in o['lamps'])),reach=22.0,label_at=V(0,-14),grab=V(10,12))))
        elif kind=='standing': # floor lamp with its own switch
            d=nm('FloorLamp'); s.spr(d,'floor_lamp',x,179); s.light(d+'Light',x+19,196,kind=1,color=Raw('Color(1, 0.62, 0.3, 1)'),energy=1.0,reach=70.0,switched_on=o.get('on',False))
            s.use(d+'Switch','light_switch',x+19,200,what='lamp',lights=Raw(f'Array[NodePath]([NodePath("../{d}Light")])'),on_wall=False,reach=24.0,label_at=V(0,-20),grab=V(16,20))
        elif kind=='closet':
            d=nm('Closet'); s.spr(d+'Inside','closet_inside',x,132); s.light(d+'Peek',x+52,196,kind=1,color=Raw('Color(0.5, 0.62, 0.8, 1)'),energy=0.4,reach=16.0,needs_power=False,switched_on=False)
            s.use('In'+d,'stash',x+52,200,what='closet',holds=o.get('holds',I('sheet')) if o else I('sheet'),reach=0.0); s.use(d,'closet',x+52,298,stash=N('In'+d),peek=N(d+'Peek'),grab=V(44,80),grab_at=V(0,-78),mark_at=V(0,-70),label_at=V(0,-150))
        elif kind=='stash': s.use(o.get('name') or nm('Stash'),'stash',x,o.get('y',262),what=o['what'],holds=o['holds'],reach=o.get('reach',30.0),label_at=V(0,-22),grab=o.get('grab',V(24,24)))
        elif kind=='on_floor': s.use(nm('Heap'),'stash',x,322,groups=['heaps'],on_floor=True,what='floor',reach=26.0,holds=o)
        elif kind=='thing': o=dict(o); s.use(o.pop('name'),o.pop('script'),x,o.pop('y'),**o) # anything else with a script of its own
        elif kind=='look': s.use(nm('Look'),'look_at',x,o.get('y',240),verb=o['verb'],lines=o['lines'],grab=o.get('grab',V(26,30)),label_at=V(0,-24),reach=o.get('reach',26.0))
        elif kind=='tap': s.use(nm('Tap'),'faucet',x,o['y'],falls_from=V(7,0),falls=11.0,counter_y=o['y']+14.0,reach=22.0,label_at=V(0,-60),grab=V(22,24))
        elif kind in('note','laptop','safe','weak_wall','vent','generator','fridge','barricade_spot'):
            if kind=='safe': y=o.pop('foot',300)-18
            elif kind=='generator': y=o.pop('y',274)
            elif kind=='vent': y=o.get('y',240); s.spr(nm('VentGrille'),'vent',x-30,y); y+=18
            else: y=o.pop('y',{'laptop':226,'note':190,'weak_wall':236,'fridge':200}.get(kind,220))
            if kind=='fridge': s.spr('Fridge',*(('fridge_lux',x-39,155) if o.get('lux') else ('fridge',x-28,165))); s.use('InFridge','stash',x,220,what='fridge',holds=o['holds'],reach=30.0,label_at=V(0,-60)); continue
            if kind=='vent': how,at,_=VENTS[name]; assert at==x,(name,at,x); s.use(nm('Vent'),'vent',x,y,room=name,kind=how,grille=N('VentGrille1'),leads_to=path('duct_%d'%floor),arrive_at='To_'+name,label_at=V(0,-30)); s.spot('VentHere',x); continue
            if has(kind): s.use('WallHole' if kind=='weak_wall' else nm(kind.title().replace('_','')) if kind!='generator' else 'Generator',kind,x,y,**{k:(path(v) if k in('leads_to','twin_place') else [path(p) for p in v] if k=='camera_places' else v) for k,v in o.items()})
            elif kind=='note': s.use(nm('Note'),'look_at',x,y,verb='Read',lines=[o['text'].replace('\n',' ')],reach=24.0)
        elif kind=='fireplace':
            s.spr('Fireplace','fireplace',x,203); s.light('FireGlow',x+62,278,kind=1,color=Raw('Color(1, 0.52, 0.2, 1)'),energy=1.0,reach=130.0,needs_power=False,switched_on=False)
            s.use('FireSwitch','light_switch',x+62,262,what='gas fire',lights=Raw('Array[NodePath]([NodePath("../FireGlow")])'),on_wall=False,reach=30.0,label_at=V(0,-60),grab=V(42,26))
        elif kind=='stairs_in': # x is its left end; the way up is in Building.UPSTAIRS
            s.spr('Stairs','stairs_in',x,84); s.use('Up','inner_stairs',x+100,214,where='Go upstairs',leads_to=path(name+'_up'),arrive_at='FromBelow',foot=-86.0,head=82.0,rise=182.0,grab=V(90,80),mark_at=V(-66,50),label_at=V(-50,-30)); s.spot('FromAbove',x+12); UP.setdefault(name+'_up',[0,0])[0]=float(x+12)
        elif kind=='stairs_down':
            s.spr('Stairs','stairs_down',x,246); s.use('Down','inner_stairs',x+60,270,where='Go downstairs',leads_to=path(hall_name),arrive_at='FromAbove',foot=-40.0,head=40.0,rise=-40.0,grab=V(84,30),mark_at=V(-30,20),label_at=V(0,-50)); s.spot('FromBelow',x+20); UP.setdefault(name,[0,0])[1]=float(x+20)
        elif kind=='shaft': s.spr('Shaft','shaft',x-38,112); s.use('LookShaft','shaft',x,130,reach=34.0,grab=V(34,16),label_at=V(0,24)); s.spot('ShaftHere',x)
        elif kind=='corpse': tw,th=size('corpse'); s.spr('Body','corpse',x,324-th); s.use('Corpse','corpse',x+tw//2,308,reach=44.0,label_at=V(0,-40),what='the pockets',holds=['escape_key','key_card'])
        elif kind=='machine': s.use(nm('BrokenMachine'),'broken_machine',x,o['y'],verb='Machine',lines=['Smashed open. They took nearly everything.'],label_at=V(0,-78),grab=V(40,72))
        elif kind=='spot': s.spot(o,x)
        elif kind=='leaf': # a door between two rooms that both have a picture of their own, in the back wall
            w.frame(x); s.spr(nm('Leaf'),o.get('look','door'),x,145); s.use(o['name'],o.get('script','room_door'),x+29,200,where=o['where'],leads_to=path(o['to']),arrive_at=o['at'],metal=True,label_at=V(0,-48),**o.get('more',{})); s.spot(o['spot'],x+29)
        elif kind=='glow': s.light(nm('Glow'),x,o['y'],kind=1,color=Raw(o['c']),energy=o.get('e',.6),reach=float(o['reach']),needs_power=o.get('power',True))
        elif kind=='board': w.shelfboard(x,*o)
        elif kind=='text': s.text(nm('Text'),o[0],x,o[1],o[2],o[3] if len(o)>3 else 1)
        else:
            tw,th=size(kind); o=o if isinstance(o,dict) else {}
            s.spr(nm(kind.title().replace('_','')),kind,x,o.get('y',o.get('foot',300)-th),3 if kind in FRONT or kind.startswith('fig') or kind=='plant_stems' else 1,**({'flip_h':True} if o.get('flip') else {}))
            if kind in WASHES: rim,sp=WASHES[kind]; y=o.get('y',o.get('foot',300)-th); s.use(nm('Shower'+'Bath'*(kind=='tub_free')),'shower',x+tw//2,250,spout=float(sp-tw//2),head=float(y+20),foot=float(y+th-6),reach=30.0,label_at=V(0,-90),grab=V(tw//2-4,50),mark_at=V(0,-30),is_bath=kind=='tub_free',**({'curtained':True} if kind=='police_shower' else {}),**({'front':N(kind.title().replace('_','')+str(n[kind.title().replace('_','')])),'rim':float(rim)} if rim else {}))
    for k,x,*a in parts: # what the wall itself is taken by
        r_={'window':(-10,118),'open_window':(-10,118),'escape':(-10,118),'balcony':(-8,118),'front':(-7,65),'note':(-14,14),'closet':(0,104),'fireplace':(0,124),'leaf':(-7,65),'stairs_in':(0,200),'shelfboard':(0,60),'vent':(-32,32) if a and isinstance(a[0],dict) and a[0].get('y',240)>150 else (0,0)}.get(k)
        if r_: s.busy.append((x+r_[0],x+r_[1]))
    swings=[(x-60,x) for x in walls[1:-1]]
    def seg(x): lo=max([a for a in walls if a<=x+6]); return lo+(34 if lo>40 else 14),min([a for a in walls if a>lo+6]+[width-40])-2
    for n_,x,k_ in s.later: k=s.free(x,15,202,224,*seg(x),swings); s.busy.append((k-9,k+9)); s.use(n_,'light_switch',k,212,**k_)
    if door_x and name not in('machine_room','storage_24','mailroom_20') and has('intercom'):
        d=door_x[0]; k=s.free(d-44 if d>width/2 else d+44,20,184,216,*seg(d)); s.use('Intercom','intercom',k,200,broken=name not in INTERCOMS,reach=22.0,label_at=V(0,-34),grab=V(12,18))
    lo=[a for a in walls]
    s.litter(70,width-70,s.some(int(s.rnd.integers(3,6)))) if not name.endswith('_up') and not name.startswith('apt_26') else None
    w.save('wall_'+name); s.save(name)
INTERCOMS=('apt_2508','apt_2404','apt_2507','apt_2601','apt_2602')
WASHES={'shower':(0,38),'bathtub':(66,44),'tub_curtain':(95,64),'tub_free':(8,54)}
LOCKS='locked' in open(G+'scripts/side_door.gd').read()

QUALITY={'field_bed':.65,'bed':.9,'double_bed':.95,'bed_red':.85,'bed_metal':.7,'bunk_bed':.65,'steel_bunk':.7,'mattress':.45,'king_bed':1.0}
KITCHENS={'wood':(34,144,56,94,79),'white':(21,104,42,93,77),'green':(119,27,108,93,80),'lux':(48,168,60,92,76)} # tap, stove, cabinets, counter, spout
TVS={'tv_wall':(44,18,54,30),'tv_stand':(42,20,60,34),'tv_lux':(64,29,106,54)}
DOORS={}; UP={}; WIN={}
import re
VENTS={m[1]:(m[2],float(m[3]),float(m[4])) for m in re.finditer(r'"(\w+)": \["(\w+)", ([\d.]+), ([\d.]+)\]',open(G+'scripts/building.gd').read().split('static var VENTS')[1].split('}')[0])}
DROPS=[(m[1],float(m[2]),float(m[3])) for m in re.finditer(r'\["(\w+)", ([\d.]+), ([\d.]+)\]',open(G+'scripts/building.gd').read().split('static var DROPS')[1].split('\n')[0])]
def stairwell(name,floor,parts):
    w=Room(760,'7a7f80',floor); w.concrete({25:'7a7f80',24:'6a716c',26:'857f78'}[floor]); w.tiles(40,720,'565b5d'); s=Scene(); W_=760
    # flights: one going up at the left, one going down at the right, seen from the side behind a railing
    def flight(x0,dir_,up):
        for i in range(13):
            x=x0+dir_*i*13; y=(292-i*13) if up else 292
            if up: w.box(min(x,x+13*dir_),y-13,max(x,x+13*dir_),y,'8d9396'); w.box(min(x,x+13*dir_),y-13,max(x,x+13*dir_),y-11,'a9afb1'); w.box(min(x,x+13*dir_),y,max(x,x+13*dir_),292,'34383d')
    w.box(43,60,122,112,'0a0b0e'); w.box(122,60,125,112,'3d434c'); w.box(43,106,60,136,'0a0b0e') # the hole in the ceiling that the stairs go up through
    flight(210,-1,True)
    for i in range(0,166): w.box(209-i,292-i-54,210-i,292-i-51,'2a2d31'); w.box(209-i,292-i-54,210-i,292-i-53,'5d6468')
    for i in range(0,157,26): w.box(206-i,292-i-52,208-i,292-i-8,'2a2d31')
    w.box(37,60,43,FB,'3d434c'); w.box(0,60,37,FB+3,'191c22')
    # the way down: an opening in the back wall with steps sinking away
    w.box(500,132,640,292,'191c22'); w.box(506,138,634,292,'0c0d10')
    for i in range(9): c=w.tone('565c60',1-i*.095); w.box(506+i*4,292-(i+1)*7,634-i*4,292-i*7,c); w.box(506+i*4,292-(i+1)*7,634-i*4,292-(i+1)*7+1,w.tone(c,1.25))
    s.node('Stairwell%d'%floor,'Node2D',None,visibility_layer=15,script=s.G('level'),place_name='Stairwell',floor_number=floor,width=float(W_),walk_from=66.0,walk_to=694.0,window_top=139.0,ceiling=112.0,city_y=128.0,gloom=.03,reflection=.8,haze=1.0,lamps_work_by_day=True,power=True,near_things=['pipe 300'])
    s.spr('Wall','wall_'+name,0,0); s.text('Number',str(floor),428,128,'c9c6b4' if floor>24 else 'b4beb2',9)
    parts(w,s); w.save('wall_'+name); s.save(name)

