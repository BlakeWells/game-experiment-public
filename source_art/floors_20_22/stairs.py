# The stairwells and the fire escape: places whose floor goes up and down. Needs rooms.py. Level.steps holds the heights.
# Every place has a flight up at its left end and one down at its right end, so walking on in the same direction leads on.
TREAD,RISE=14,10
UP_AT,DOWN_AT,WIDE=250,640,900 # where the flights begin
END_L,END_R=72.0,828.0
def heights(up,down,landing=None):
    p=[]
    if landing is not None: p+=[(66,landing),(UP_AT-landing*1.4,landing),(UP_AT,0)]
    elif up: p+=[(UP_AT-196,140),(UP_AT,0)]
    if down: p+=[(DOWN_AT,0),(DOWN_AT+down*1.4,-down)]
    return Raw('PackedVector2Array('+', '.join(f'{float(a)}, {float(b)}' for a,b in p)+')')
class Flights:
    """Draws into an RGBA picture; the rail in front of the walkers is a picture of its own."""
    def __init__(s,a,c,open_=False): s.a=a; s.c=c; s.open=open_; s.f=np.zeros_like(a)
    def box(s,x0,y0,x1,y1,c,on=None):
        on=s.a if on is None else on; x0,x1,y0,y1=max(int(x0),0),int(x1),max(int(y0),0),int(y1)
        if x1>x0 and y1>y0: on[y0:y1,x0:x1]=[*hx(c),255]
    def tone(s,c,k): return '%02x%02x%02x'%tuple(int(min(255,v*k)) for v in hx(c))
    def step(s,x,h,last): # one tread: its top is as deep as the floor, its side goes down to the ground
        c=s.c; b=s.box; w=TREAD; t=1-.012*abs(h)/10
        b(x,292-h,x+w,342-h,s.tone(c,t)); b(x,292-h,x+w,293-h,s.tone(c,.7)); b(x,341-h,x+w,343-h,s.tone(c,1.32))
        for y in(304,322): b(x,y-h,x+w,y-h+1,s.tone(c,t*.92))
        b(x,292-h,x+1,342-h,s.tone(c,.72)); b(x+w-1,292-h,x+w,342-h,s.tone(c,t*1.1))
        if s.open:
            for y in range(294,341,4): b(x+2,y-h,x+w-2,y-h+1,s.tone(c,.62))
            b(x,343-h,x+w,352-h,s.tone(c,.62)); b(x,351-h,x+w,352-h,s.tone(c,.4))
        else:
            b(x,343-h,x+w,H,s.tone(c,.46)); b(x,343-h,x+w,347-h,s.tone(c,.6))
    def flight(s,x,dir_,n,up):
        for i in range(n):
            h=(i*RISE+6)*(1 if up else -1); s.step(x+(dir_*i-(dir_<0))*TREAD if dir_<0 else x+i*TREAD,h,i==n-1)
    def rail(s,x0,h0,x1,h1,c='6f7880',every=28,front=True):
        on=s.f if front else s.a; base=342 if front else 292; hi=64 if front else 58; L=abs(x1-x0); q=1 if x1>x0 else -1
        for i in range(L):
            x=x0+q*i; h=int(round(h0+(h1-h0)*i/max(L-1,1))); b=lambda *k:s.box(*k,on)
            b(x,base-h-hi,x+1,base-h-hi+3,c); b(x,base-h-hi,x+1,base-h-hi+1,s.tone(c,1.35)); b(x,base-h-hi+30,x+1,base-h-hi+31,s.tone(c,.75))
            if i%every<2: b(x,base-h-hi+3,x+1,base-h,s.tone(c,.8 if i%every else 1.0))
q=np.zeros((14,18,4),np.uint8); fb=Flights(q,'000000'); fb.box(0,0,18,14,'2f343c'); fb.box(1,1,17,13,'e8eadf'); [fb.box(x,1,x+1,13,'59605f') for x in(5,9,13)]; fb.box(1,6,17,7,'59605f'); Image.fromarray(q).save(O+'bulkhead.png')
q=np.zeros((90,107,4),np.uint8); fb=Flights(q,'000000') # the rail of the fire escape, seen from inside through the panes
for a_,b_ in((0,52),(55,107)):
    fb.box(a_,52,b_,55,'59626b'); fb.box(a_,52,b_,53,'8a9298'); fb.box(a_,72,b_,74,'4a5259')
    for x in range(a_+4,b_,14): fb.box(x,55,x+2,90,'4a5259')
Image.fromarray(q).save(O+'escape_rail.png')
# --- places
def place(name,title,floor,a,s,fl,steps,**k):
    Image.fromarray(a).save(O+'wall_'+name+'.png'); Image.fromarray(fl.f).save(O+'front_'+name+'.png')
    s.spr('FrontRail','front_'+name,0,0,k.pop('front_layer',3)); s.save(name)
    DOORS[name]=(float(WIDE),None)
def level(s,name,title,floor,steps,left,right,walk,**k):
    s.node(name.title().replace('_',''),'Node2D',None,visibility_layer=15,script=s.G('level'),place_name=title,floor_number=floor,width=float(WIDE),walk_from=walk[0],walk_to=walk[1],steps=steps,**({'left_to':path(left)} if left else {}),**({'right_to':path(right)} if right else {}),**k)
    s.spr('Wall','wall_'+name,0,0)

def stairwell(floor,wall,steel):
    name=f'stairs_{floor}'; w=Room(WIDE,wall,floor); w.concrete(wall); w.tiles(40,WIDE-40,'565b5d'); s=Scene(); s.rnd=np.random.default_rng(floor)
    up,roof,down={26:(0,None,140),25:(140,None,140),24:(140,None,44)}[floor]
    # the shaft above the flight up, and the one below the flight down
    top=112 if not roof else 40
    gone=floor==26
    if roof: w.plaster; w.box(43,40,300,112,wall); w.box(43,36,300,44,'2f343c'); w.box(297,40,303,112,'3d434c')
    elif gone: # the flight up has come down: a shaft, a broken edge and a grille far above
        w.box(43,36,300,112,wall); w.box(43,32,300,38,'2f343c'); w.box(297,36,303,112,'3d434c'); w.box(43,36,300,60,w.tone(wall,.62))
        for x_,y_,l_ in((214,112,34),(238,118,28),(262,109,20)): w.box(x_,y_-14,x_+l_,y_,'7c8285'); w.box(x_,y_,x_+l_,y_+4,'4b5053'); [w.box(x_+k,y_+4,x_+k+1,y_+10+k%7,'6d4a34') for k in range(3,l_,8)]
    else: w.box(43,0,200,112,'121419'); w.box(43,60,200,112,w.tone(wall,.34)); w.box(200,60,206,114,'3d434c'); w.box(43,0,200,60,w.tone(wall,.2))
    w.box(DOWN_AT,292,WIDE-40,H,w.tone(wall,.4)); w.box(DOWN_AT,292,WIDE-40,294,'2a2d31')
    for y in(320,352): w.box(DOWN_AT,y,WIDE-40,y+1,w.tone(wall,.3))
    a=np.dstack([w.R,np.full((H,WIDE),255,np.uint8)]); fl=Flights(a,'7c8285')
    if roof:
        fl.flight(UP_AT,-1,7,True); x=UP_AT-7*TREAD
        for X in range(x-TREAD,39,-TREAD): fl.step(max(X,43),70,False)
        fl.box(43,342-70,x,343-70,'a9afb1'); fl.rail(UP_AT,0,x,70,steel); fl.rail(x,70,43,70,steel); fl.rail(UP_AT,0,x,70,steel,front=False)
    elif not gone: fl.flight(UP_AT,-1,14,True); fl.rail(UP_AT,0,UP_AT-196,140,steel); fl.rail(UP_AT,0,UP_AT-196,140,steel,front=False)
    n=14 if down==140 else 6
    fl.flight(DOWN_AT,1,n,False); fl.rail(DOWN_AT,0,DOWN_AT+n*TREAD,-n*RISE,steel); fl.rail(DOWN_AT,0,DOWN_AT+n*TREAD,-n*RISE,steel,front=False)
    fl.box(WIDE-40,60,WIDE,H,'191c22'); fl.box(WIDE-43,CR,WIDE-40,H,'3d434c'); fl.box(0,0,40,H,'191c22'); fl.box(40,36 if gone else 60,43,H,'3d434c')
    level(s,name,'Stairwell',floor,heights(up,down,roof),'stairs_%d'%(floor+1) if up else None,'stairs_%d'%(floor-1) if floor>24 else None,(END_L if up else 66.0,END_R if floor>24 else 694.0),window_top=139.0,ceiling=20.0,floor_bottom=378.0,city_y=128.0,gloom=.03,reflection=0.0,haze=1.0,lamps_work_by_day=True,power=True,near_things=['pipe 470'])
    s.text('Number',str(floor),520,140,'c9c6b4' if floor>24 else 'b4beb2',9)
    s.spr('Door','stair_door',402,132); s.use('ToHallway','room_door',440,200,where=f'Floor {floor}',leads_to=path(f'hall_{floor}_west'),arrive_at='FromStairs',grab=V(38,80),label_at=V(0,-50)); s.spot('WayIn',440)
    s.spr('Sign','exit_sign',431,112); s.light('Glow',440,119,kind=1,color=Raw('Color(0.12, 0.62, 0.42, 1)'),energy=.62,reach=24.0,needs_power=False)
    s.spr('Lamp1','lamp',332,112); s.light('Lamp1Light',340,114,color=WARM if floor==26 else COLD,energy=.7,reach=330.0,flicker={26:0.0,25:.5,24:.8}[floor])
    for n_,x_,y_ in(('Up',150,72 if not gone else None),('Down',750,176)): # a small lamp behind a grid over each flight
        if y_: s.spr('Bulkhead'+n_,'bulkhead',x_-9,y_-5); s.light('Bulkhead'+n_+'Light',x_,y_+4,kind=1,color=WARM if floor==26 else COLD,energy=.5,reach=62.0,flicker=.5 if floor==24 and n_=='Up' else 0.0)
    if up: s.text('SignUp',str(floor+1),262,150,'79818a',3); s.spot('FromLeft',END_L+3)
    if floor>24: s.text('SignDown',str(floor-1),WIDE-262-20,150,'79818a',3); s.spot('FromRight',END_R-3)
    if gone:
        s.text('SignRoof','ROOF',216,150,'79818a',2); s.spr('HighGrille','vent',150-28,62); s.use('HighVent','high_vent',150,230,leads_to=path('roof_access'),arrive_at='FromVent',grille=N('HighGrille'),mark_at=V(0,-150),label_at=V(0,-60),grab=V(34,100),grab_at=V(0,70)); s.spot('FromAbove',178)
        s.spr('Fallen1','barricade',64,214); s.spr('Fallen2','rubble',52,316,3); s.spr('Fallen3','rubble',196,322,3); s.use('LookFallen','look_at',90,262,verb='Look at the stairs',lines=['The flight to the roof has come down. Cut through at the top, all in one line.'],reach=20.0,grab=V(40,40),label_at=V(0,-50))
        s.light('HighLamp',150,64,kind=1,color=COLD,energy=.8,reach=80.0); s.use('Generator','generator',566,274); s.use('NoteGenerator','note',590,190,title='On the wall',text='GENERATOR, FLOOR 26\\nOnly if the mains fail.\\nLamps and pumps of this\\nfloor. Bring a spark plug,\\nresidents keep taking it.')
    if floor==25: s.use('ChainGate','stair_gate',UP_AT+4,0,clears='chained',look='chain',pins=5,mark_at=V(6,230),label_at=V(6,150)); s.litter(470,620,['paper','news','cup','can'])
    if floor==24:
        s.litter(280,600,['paper','rag','bottle','wood']); s.spr('Rubble1','barricade',706,214); s.spr('Rubble2','rubble',690,316,3); s.spr('Rubble3','rubble',770,322,3); s.spr('Boxes','boxes',790,262); s.spr('HandMarks','hand_marks',600,214)
        s.use('LookDown','look_at',710,270,verb='Look down',lines=['Filled up to the ceiling. Someone wanted nothing to come up here.'],grab=V(50,60),label_at=V(0,-80),reach=40.0)
    place(name,None,floor,a,s,fl,None)

STEEL='4a5259'
def fire_escape(floor,room_):
    name=f'escape_{floor}'; r=np.random.default_rng(floor+80); EDGE=690; a=np.zeros((H,WIDE,4),np.uint8); s=Scene(); s.rnd=r
    fl=Flights(a,STEEL,True); b=fl.box
    for y in range(0,H,8): # bricks, painted once
        b(0,y,EDGE,y+8,'6b6460'); b(0,y,EDGE,y+1,'57504d')
        for x in range((y//8%2)*10,EDGE,20): b(x,y,x+1,y+8,'57504d')
    m=r.random((H//8+1,EDGE//10+1)); 
    for j,i in np.argwhere(m<.07): b(i*10+(j%2)*10+1,j*8+1,min(i*10+(j%2)*10+20,EDGE),j*8+8,['75706b','625a56'][(i+j)%2])
    for y in(40,356): b(0,y,EDGE,y+7,'8a8681'); b(0,y,EDGE,y+1,'a5a19b'); b(0,y+7,EDGE,y+8,'4b4542')
    b(EDGE-12,0,EDGE,H,'7b7570'); b(EDGE-1,0,EDGE,H,'4b4542'); b(EDGE-12,0,EDGE-11,H,'8f8984')
    a[356+8:,:EDGE,:3]=(a[356+8:,:EDGE,:3]*.55).astype(np.uint8)
    b(300,0,306,H,'59605f'); b(300,0,301,H,'79818a') # a drain pipe
    wx=430 # the window
    b(wx-6,130,wx+113,238,'8a8681'); b(wx-6,130,wx+113,131,'a5a19b'); b(wx-2,136,wx+109,232,'23272e'); b(wx-10,234,wx+117,240,'a5a19b'); b(wx-10,239,wx+117,241,'4b4542')
    for x0 in(wx,wx+55):
        b(x0,138,x0+52,230,'1d2830')
        for y in range(142,228,6): b(x0,y,x0+52,y+1,'2c3a42')
        for i in range(30): b(x0+8+i//2,138+i*3,x0+14+i//2,141+i*3,'31434d')
    b(wx+52,138,wx+55,230,'4e555f')
    up=floor<26; down=floor>24
    # the platform: a grating from the wall to the rail
    x0,x1=(UP_AT if up else 60),(DOWN_AT if down else EDGE-20)
    b(x0,292,x1,342,STEEL); b(x0,292,x1,293,'2f343c')
    for y in range(295,341,4): b(x0,y,x1,y+1,'31373d')
    for x in range(x0,x1,30): b(x,292,x+1,342,'5d666e')
    b(x0,341,x1,343,'6f7880'); b(x0,343,x1,352,'31373d'); b(x0,351,x1,352,'23272e')
    for x in(x0+30,x1-40): # brackets into the wall
        for i in range(40): b(x+i//2,352+i,x+i//2+4,353+i,'2f343c')
    if up: fl.flight(UP_AT,-1,19,True); fl.rail(UP_AT,0,UP_AT-266,190); fl.rail(UP_AT,0,UP_AT-266,190,front=False) # on past the edge of the picture
    if down: fl.flight(DOWN_AT,1,18,False); fl.rail(DOWN_AT,0,DOWN_AT+252,-180); fl.rail(DOWN_AT,0,DOWN_AT+252,-180,front=False)
    fl.rail(x0,0,x1,0,every=14)
    if not up: b(x0-3,342-64,x0+1,352,'6f7880',fl.f)
    if not down: b(x1-1,342-64,x1+3,352,'6f7880',fl.f)
    level(s,name,'Fire escape',floor,heights(140 if up else 0,140 if down else 0),f'escape_{floor+1}' if up else None,f'escape_{floor-1}' if down else None,(END_L if up else 86.0,END_R if down else float(EDGE-44)),window_top=0.0,ceiling=0.0,floor_top=396.0,floor_bottom=398.0,city_y=128.0,city_x=2600.0,gloom=1.0,reflection=0.0,outdoors=True)
    s.node('Air','Node2D','.',script=s.G('window_light'),panes=Raw(f'PackedVector2Array(0, {WIDE})'),open=0.4)
    s.text('Number',str(floor),350,150,'a5a19b',6)
    s.use('ClimbIn','escape_window',wx+54,190,where=f'Climb into {room_[4:]}',leads_to=path(room_),arrive_at='FromEscape',grab=V(56,48),label_at=V(0,-40),mark_at=V(0,30)); s.spot('FromInside',wx+54)
    if up: s.spot('FromLeft',END_L+3)
    if down: s.spot('FromRight',END_R-3)
    if floor==25: s.use('EscapeGate','stair_gate',UP_AT+4,0,clears='escape_shut',look='gate',key='escape_key',pins=0,mark_at=V(6,230),label_at=V(6,150)); s.litter(330,600,['can','rag'])
    if floor==24: s.use('LookDown','look_at',610,270,verb='Look down',lines=['The ladder below is gone. Cut, not broken.','Twenty-three floors. Somebody took the next one away so that nothing could climb up.'],grab=V(40,60),label_at=V(0,-70)); s.litter(330,600,['bottle','cup','news'])
    if floor==26: s.spr('Chair','lounge_chair',150,241); s.use('Stash1','stash',196,270,what='chair',holds=I('cigarettes'),reach=24.0,label_at=V(0,-24))
    place(name,None,floor,a,s,fl,None)
for f_,w_,c_ in((26,'857f78','8a7650'),(25,'7a7f80','6f7880'),(24,'6a716c','6f7880')): stairwell(f_,w_,c_)
for f_,r_ in((26,'apt_2606'),(25,'apt_2506'),(24,'apt_2406')): fire_escape(f_,r_)

def roof_access(): # the room behind the grille: where the stairs used to come out, and the sealed door to the roof
    name='roof_access'; W_=900; w=Room(W_,'6f7476',261); w.concrete('6f7476'); w.tiles(40,W_-40,'4f5557'); s=Scene(); s.rnd=np.random.default_rng(261)
    w.box(300,132,486,284,w.tone('6f7476',.86)); w.box(300,132,486,134,w.tone('6f7476',.6))
    for y in(150,238): w.box(43,y,W_-43,y+2,w.tone('6f7476',.8))
    for x in range(640,W_-60,26): w.box(x,FT+4,x+15,FT+7,'b59a4a')
    w.box(76,300,136,334,'0a0b0e'); w.box(74,298,138,300,'8b9390'); w.box(74,334,138,336,'8b9390'); w.box(74,298,76,336,'6b7577'); w.box(136,298,138,336,'6b7577')
    s.node('RoofAccess','Node2D',None,visibility_layer=15,script=s.G('level'),place_name='Below the roof',floor_number=26,width=float(W_),walk_from=66.0,walk_to=float(W_-76),window_top=139.0,ceiling=112.0,city_y=128.0,gloom=.03,reflection=.0,haze=1.0,lamps_work_by_day=True,power=True,near_things=['pipe 520'])
    s.spr('Wall','wall_'+name,0,0)
    s.use('DownVent','high_vent',106,304,leads_to=path('stairs_26'),arrive_at='FromAbove',above=True,label_at=V(0,-60),grab=V(34,26)); s.spot('FromVent',150)
    s.spr('Locker1','file_cabinet',204,241); s.use('Stash1','stash',222,262,what='filing cabinet',holds=I('batteries','bandage'),reach=26.0,label_at=V(0,-50),grab=V(18,28))
    s.spr('Cot','mattress',330,274); s.use('Sleep1','bed',386,280,quality=0.4,reach=36.0,label_at=V(0,-46),grab=V(56,20)); s.spr('Marks','hand_marks',470,196)
    s.use('Note1','note',420,196,title='Scratched into the plaster',text='DAY 1. The soldiers strapped\\nit shut. I can hear them\\nwalk up there.\\nThey ask through the box if\\nI am a person. I say yes.\\nThen something behind me\\nsays yes as well.')
    s.spr('Crate','ammo',524,250); s.use('Stash2','stash',582,272,what='crate',holds=I('water','beans'),reach=30.0,label_at=V(0,-30),grab=V(56,24))
    s.spr('Lamp1','lamp',448,112); s.light('Lamp1Light',456,114,color=COLD,energy=.6,reach=330.0,flicker=.3)
    s.spr('Lamp2','lamp',700,112); s.light('Lamp2Light',708,114,color=WARM,energy=.6,reach=330.0)
    s.spr('DoorPic','stair_door',750,132); s.spr('Straps','door_straps',746,130); s.use('RoofDoor','roof_door',788,200,where='Go out onto the roof',leads_to=path('roof'),arrive_at='FromBelow',straps=N('Straps'),grab=V(42,84),label_at=V(0,-50),mark_at=V(0,10))
    s.spot('FromRoof',788); s.spr('ExitSign','exit_sign',779,112); s.light('Glow',788,119,kind=1,color=Raw('Color(0.85, 0.2, 0.14, 1)'),energy=.6,reach=40.0,needs_power=False)
    s.spr('Box','intercom',684,196); s.use('DoorIntercom','intercom',692,210,label_at=V(0,-40),grab=V(16,22),reach=30.0)
    s.litter(180,640,['paper','can','cup','rag'])
    w.save('wall_'+name); s.save(name); DOORS[name]=(float(W_),None)
roof_access()
