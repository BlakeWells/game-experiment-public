# Floors 22, 21 and 20: their halls, stairwells and fire escapes, and the mail room. The police: ../nypd/nypd.py. The rooms of 22: ../floor_22/luxury.py.
#   python3 floors_20_22.py && python3 flats.py && python3 duct_ring.py ../.. 23 22 21 20
# The tables in building.gd are written by hand and have to fit: doors are 29 right of their x, elevators 45, stairs 38.
# Floor 22 belonged to four rich households who locked themselves in. Floor 21 stood under water. Floor 20 is where one changed from the
# elevator of the upper floors to the one down to the lobby; the police had a checkpoint between the two.
import os,sys; HERE=os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
exec(open(HERE+'rooms.py').read())
from PIL import ImageDraw
HALL_=hall
def art(n,w,h,f): i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); f(lambda x0,y0,x1,y1,c:d.rectangle([x0,y0,x1-1,y1-1],fill='#'+c)); i.save(O+n+'.png')
TINY={'P':'111101111100100','O':'111101101101111','L':'100100100100111','I':'111010010010111','C':'111100100100111','E':'111100110100111','N':'101111111111101','Y':'101101010010010','D':'110101101101110'}
def write(b,t,x,y,c):
    for ch in t:
        for i,on in enumerate(TINY.get(ch,'0'*15)):
            if on=='1': b(x+i%3,y+i//3,x+i%3+1,y+i//3+1,c)
        x+=4
def police_barrier(b): # a blue trestle
    for x in(10,82): b(x,16,x+5,50,'2f4a72'); b(x,16,x+1,50,'4f6c98'); b(x-6,47,x+11,51,'263b5c')
    b(0,6,98,22,'35568a'); b(0,6,98,8,'5377ad'); b(0,20,98,22,'263b5c'); b(4,10,94,18,'c9ccc6'); write(b,'POLICE LINE',28,12,'263b5c')
art('police_barrier',98,52,police_barrier)
def detector(b): # a frame that one walks through, around the door
    for x in(0,76): b(x,14,x+8,164,'59636d'); b(x,14,x+1,164,'7f8a94'); b(x+7,14,x+8,164,'3d454e'); [b(x+3,y,x+5,y+8,'39424b') for y in range(30,150,18)]; b(x-0,160,x+8,164,'2b3138')
    b(0,0,84,16,'59636d'); b(0,0,84,1,'7f8a94'); b(0,15,84,16,'3d454e'); b(28,4,56,12,'1b2026'); write(b,'NYPD',34,6,'7fa6d8'); b(8,6,12,10,'7a2a22')
art('detector',84,164,detector)
def booth_window(b): # thick glass with a slot, light behind it
    b(0,0,128,84,'2f343c'); b(0,0,128,2,'59636d'); b(4,5,124,72,'1a2228'); b(6,7,122,70,'31444c')
    for y in range(9,30,3): b(6,y,122,y+1,'52626a')
    b(6,30,122,31,'26343b'); b(18,44,40,70,'233038'); b(22,36,36,46,'233038'); b(70,54,104,70,'233038'); b(84,48,90,54,'233038')
    for k in range(26): b(46+k//2,10+k*2,50+k//2,12+k*2,'3d525b')
    b(63,5,65,72,'2f343c'); b(48,64,80,70,'1a2228'); b(0,72,128,84,'4a535c'); b(0,72,128,74,'7f8a94'); b(46,76,82,79,'14181c')
art('booth_window',128,84,booth_window)
def evidence_locker(b): # a cage with shelves, tagged bags in it
    b(0,0,96,124,'3b444d'); b(4,6,92,118,'161b20')
    for y in(32,60,88,114): b(4,y,92,y+4,'4d5862'); b(4,y,92,y+1,'6b7781')
    for x,y,w,h,c in((8,16,16,16,'8a7a55'),(28,20,12,12,'7d8288'),(46,12,20,20,'8a7a55'),(72,22,14,10,'5d6f7f'),(10,46,24,14,'6a5a48'),(42,48,14,12,'8a7a55'),(62,44,22,16,'7d8288'),(8,72,18,16,'8a7a55'),(34,76,28,12,'4e5b52'),(70,70,16,18,'8a7a55'),(10,98,30,16,'5b4a3e'),(50,100,18,14,'7d8288'),(74,98,12,16,'8a7a55')): b(x,y,x+w,y+h,c); b(x,y,x+w,y+1,'a59a80'); b(x+w//2-2,y+4,x+w//2+3,y+8,'cfcabb')
    for x in range(4,92,6): b(x,6,x+1,118,'59646e')
    b(46,0,50,124,'4d5862'); b(0,0,96,2,'76828c'); b(50,56,56,68,'8f9aa4'); b(52,60,54,64,'1b2026'); b(0,120,96,124,'252b31')
art('evidence_locker',96,124,evidence_locker)
def letter_boxes(b):
    b(0,0,148,92,'6d6552'); b(0,0,148,2,'9b9072')
    for j in range(5):
        for i in range(10):
            x,y=4+i*14,5+j*17; open_=(i*7+j*3)%11==0; b(x,y,x+13,y+15,'4a4538'); b(x,y,x+12,y+14,'24221c' if open_ else 'a08d54'); 
            if open_: b(x-1,y+1,x+1,y+14,'c4ab6c'); b(x+3,y+9,x+10,y+13,'c9c4b2')
            else: b(x,y,x+12,y+1,'c4ab6c'); b(x+3,y+3,x+9,y+5,'5c5236'); b(x+9,y+9,x+11,y+11,'5c5236')
art('letter_boxes',148,92,letter_boxes)
def sort_table(b):
    b(0,0,132,6,'86705a'); b(0,0,132,1,'a58c72'); b(0,5,132,6,'5e4d3d')
    for x in(6,120): b(x,6,x+6,46,'59493b')
    b(12,34,120,38,'6a5645'); [b(x,24,x+22,34,c) for x,c in((16,'8a7a55'),(44,'7d8288'),(80,'8a7a55'))]
art('sort_table',132,46,sort_table)
LOCK=lambda pins,sturdy,**k:dict(pins=pins,sturdy=sturdy,**k)
door=lambda x,no,lock=None,**k:('door',x,dict(no=no,to='apt_'+no,**({'lock':lock} if lock else {}),**k))
OFF_={'on':False}
def lamp(x,e=.7,f=0,on=True,c=None): return ('lamp',x,{'e':e,**({'f':f} if f else {}),**({} if on else OFF_),**({'c':c} if c else {})})
W3=Raw('Color(1, 0.74, 0.46, 1)')
def halls_():
    # 22: four rich apartments and what serves them, behind glass on every side. They locked themselves in on the first day.
    # The apartments and rooms are made by ../floor_22/luxury.py.
    room_=lambda x,no,plate,to,where: ('door',x,{'no':no,'plate':plate,'to':to,'where':where})
    hall(22,'north',1700,[('plant_big',52,{'foot':300}),('big_window',150),('pool_bench',224,{'foot':300}),('niche',440),('lift',600,{}),lamp(645,.75,c=W3),('box',770,{}),('camera',834),('big_window',890),('lounge_chair',930,{'foot':301}),('table_lux',1000,{'foot':301}),('look',1048,{'verb':'Look at the visitors\' book','lines':['The last guest signed on the first day. Under it, in a neat hand: NO MORE GUESTS.'],'y':262}),
      door(1220,'2202',LOCK(6,14)),lamp(1249,.7,.3,c=W3),('sculpture',1352,{'foot':300}),('look',1372,{'verb':'Look at the statue','lines':['It has no face. The plate says it never had one.'],'y':220}),room_(1440,'StoreA','STORE','storage_22_north','Storage closet'),lamp(1469,.6,.5,False),('art_tall',1572,{'y':150}),('console',1580,{'foot':300})],[],221)
    hall(22,'east',1300,[('console',70,{'foot':300}),('art_big',70,{'y':126}),door(210,'2203',LOCK(6,14)),lamp(239,.7,.4,c=W3),('sculpture',330,{'foot':300}),('big_window',420),('pool_bench',496,{'foot':300}),('box',720,{}),('niche',790),room_(900,'Tech','TECH','machine_22','Machine room'),lamp(929,.7,.5,c=W1),('camera',1030),('plant_big',1040,{'foot':300}),room_(1140,'StoreB','STORE','storage_22_east','Storage closet')],[],222)
    hall(22,'south',1500,[('plant_big',60,{'foot':300}),door(160,'2204',LOCK(6,14)),lamp(189,.7,.3,c=W3),('sculpture',300,{'foot':300}),('big_window',400),('lounge_chair',440,{'foot':301}),('lounge_chair',580,{'foot':301,'flip':True}),('box',704,{'plug':True}),('stairs',780,{'to':'stairs_22','script':'floor_door','more':{'inside':True}}),lamp(818,.8),
      ('look',960,{'verb':'Read the notice','lines':['RESIDENTS\' AGREEMENT. The stairs stay locked. The elevator stays off. We do not answer the door, whoever it says it is.','Four signatures. The ink of the last one has run.'],'y':190}),('art_tall',928,{'y':146}),room_(1030,'Linen','WASH','laundry_22','Laundry'),lamp(1059,.65,.5,False),('big_window',1190),('pool_bench',1266,{'foot':300})],[],223)
    hall(22,'west',1400,[room_(120,'Work','MAIN','maintenance_22','Maintenance room'),lamp(149,.65,.4,c=W1),('big_window',270),('camera',540),room_(590,'Snack','SODA','vending_22','Vending machines'),lamp(619,.6,.6),('box',740,{'plug':True}),('art_tall',812,{'y':146}),door(920,'2201',LOCK(6,14)),lamp(949,.7,.2,c=W3),('sculpture',1050,{'foot':300}),('niche',1120),('plant_big',1212,{'foot':300}),('lounge_chair',1296,{'foot':301})],[],224)
    # 21: the pipes went, and nobody came. It is harmless until somebody brings the power back.
    hall(21,'north',1700,[('mould',90,{'y':86}),('fallen_tiles',910,{'foot':316}),('mould',1560,{'y':86}),('drip_buckets',1566,{'foot':306}),('stain',40,(180,86)),door(260,'2103',LOCK(2,4)),lamp(289,.7,.6),('niche',400),('wet_floor',500,{'foot':302}),('lift',620,{}),lamp(665,.7,.3),('suitcase',880,{'foot':304}),('stain',860,(160,70)),('box',980,{}),('lost_shoe',1070,{'foot':314}),('camera',1100),door(1180,'2104',LOCK(4,6)),lamp(1209,.7,.5),('hand_marks',1290,{'y':212}),('niche',1360),('pushchair',1470,{'foot':303}),('stain',1440,(170,60))],['pipe 560','cable 1320'],211)
    hall(21,'east',1200,[('peeled_wall',170,{'y':96}),('pump_hose',76,{'foot':306}),('fallen_tiles',1070,{'foot':314}),('stain',50,(150,64)),door(300,'2106',look='door_broken'),lamp(329,.7,.7),('water',500,{'half':64}),('loose_cables',486,{'y':85}),('box',740,{}),('low_gap',880),('niche',990),lamp(1090,.6,.5),('stain',1000,(120,50))],['cable 420','pipe 780'],212)
    hall(21,'south',1500,[('door_off',76,{'foot':296}),('look',110,{'verb':'Look at the door','lines':['Broken from inside. The splinters point out into the hall.'],'y':220,'grab':V(46,30)}),('blower',640,{'foot':304}),('mould',1000,{'y':86}),('peeled_wall',1396,{'y':100}),('stain',110,(150,70)),('niche',180),('box',340,{}),('water',470,{'half':48}),('loose_cables',458,{'y':85}),lamp(300,.65,.6),('stairs',760,{'to':'stairs_21'}),lamp(798,.75,.3),('look',924,{'verb':'Read the notice','lines':['Water shut off on 21. Residents to floor 20, please, one bag each. The police will tell you where to stand.'],'y':190}),('notices',906),('suitcase',1000,{'foot':304}),('camera',1090),door(1160,'2107',LOCK(5,8)),lamp(1189,.7,.5),('burst_case',1290,{'foot':304}),('stain',1330,(120,60))],['pipe 640','cable 1240'],213)
    hall(21,'west',1400,[('pump_hose',130,{'foot':306}),('drip_buckets',866,{'foot':306}),('peeled_wall',1190,{'y':100}),door(280,'2101',LOCK(3,5)),lamp(309,.7,.5),('stain',400,(170,80)),('glass',440,{'half':44}),('niche',640),('box',800,{'plug':True,'stuck':True}),('stain',830,(130,56)),door(980,'2102',LOCK(3,7)),lamp(1009,.7,.6),('camera',1120),('lost_shoe',1180,{'foot':312}),('rubbish_bag',1300)],['pipe 560','cable 880'],214)
    # 20: between two elevators
    hall(20,'north',2100,[('cones',1680,{'foot':310}),('plant_big',70,{'foot':300}),lamp(170,.6,.4,False),('pool_bench',150,{'foot':300}),('lift',340,{}),lamp(385,.8),('bag_scanner',462,{'foot':304}),('look',528,{'verb':'Look at the scanner','lines':['The belt still holds one bag. The picture on the screen shows what is in it: nothing, and then a hand.'],'y':262,'grab':V(60,40)}),('queue_posts',600,{'foot':308}),('camera',620),('alarm_lamp',660),('booth_window',706,{'y':150}),('glow',770,{'y':186,'c':'Color(0.75, 0.88, 1, 1)','reach':56,'e':.5}),('look',770,{'verb':'Look through the glass','lines':['Two cots, a desk, a wall of lockers. The chair behind the window is pushed back, as if somebody just stood up.'],'y':190,'grab':V(60,40)}),
      ('police_barrier',726,{'foot':312}),('door',900,{'no':'NYPD','plate':'NYPD','to':'checkpoint_20','where':'Security checkpoint'}),('detector',887,{'foot':293}),lamp(929,.8,c=W1),('floodlight',1000,{'foot':304}),('police_barrier',1050,{'foot':312}),('sandbags_low',1120,{'foot':312}),('alarm_lamp',1180),
      ('case_board',1262,{'y':146}),('look',1304,{'verb':'Look at the board','lines':['Missing. Forty faces, and under most of them somebody has written: came back.'],'y':176,'grab':V(50,28)}),('queue_posts',1236,{'foot':308}),lamp(1285,.7,.5),('look',1392,{'verb':'Read the order','lines':['NYPD CHECKPOINT. One bag each. Say your name and your floor. If you are told to wait, wait where we can see you.'],'y':194}),('notices',1378),('box',1450,{}),('camera',1520),('pool_bench',1480,{'foot':300}),
      ('door',1760,{'no':'Cells','plate':'CELL','to':'cells_20','where':'Holding cells','look':'block_door','script':'card_door','more':{'shuts_itself':True}}),lamp(1789,.7,.4,False),('niche',1890),('rubbish_bag',2010)],[],201)
    hall(20,'east',1300,[('folding_chairs',150,{'foot':304}),('bags_pile',354,{'foot':304}),('water_pallet',1170,{'foot':302}),('stash',1222,{'what':'water pallet','holds':['water'],'y':276,'reach':26.0}),('plant_big',70,{'foot':300}),door(300,'2006',LOCK(3,5)),lamp(329,.7,.3),('box',540,{}),('small_window',622),('suitcase',640,{'foot':304}),('niche',760),door(860,'2005',LOCK(4,8)),lamp(889,.7,.5,False),('camera',990),('pool_bench',1040,{'foot':300}),('papers',1180,{'foot':316})],['cable 460'],202)
    hall(20,'south',1500,[('tray_table',36,{'foot':302}),('stash',94,{'what':'trays','holds':['lighter', 'watch'],'y':250,'reach':26.0}),('coffee_table_urn',640,{'foot':302}),('stash',686,{'what':'table','holds':['mug'],'y':270,'reach':26.0}),('cones',1062,{'foot':310}),('shield_rack',1376,{'foot':302}),('look',1424,{'verb':'Look at the shields','lines':['Three shields. The one in the middle has teeth marks along its edge.'],'y':246,'grab':V(46,30)}),('niche',160),('box',320,{}),lamp(280,.65,.5,False),('pool_bench',420,{'foot':300}),('stairs',760,{'to':'stairs_20'}),lamp(798,.8),('look',920,{'verb':'Read the board','lines':['20: SECURITY. CHANGE HERE FOR LOBBY AND STREET. Somebody has crossed out LOBBY, and then STREET.'],'y':190}),('notices',902),('police_barrier',950,{'foot':312}),('camera',1070),('door',1160,{'no':'Mail','plate':'MAIL','to':'mailroom_20','where':'Mail room','lock':LOCK(3,6,locked_line='"Mail". Locked, and there is a bucket of keys on the other side of the glass.')}),lamp(1189,.7,.4),('burst_case',1300,{'foot':304}),('lost_shoe',1240,{'foot':314})],[],203)
    hall(20,'west',1300,[('evidence_boxes',160,{'foot':304}),('stash',202,{'what':'evidence boxes','holds':['scrap_metal'],'y':274,'reach':26.0}),('water_queue',500,{'foot':304}),('bags_pile',1080,{'foot':304}),('rubbish',80),door(280,'2001',LOCK(3,6)),lamp(309,.7,.4,False),('box',540,{}),('small_window',622),('camera',790),('sleeping_bag',720,{'foot':312}),door(860,'2002',LOCK(4,5)),lamp(889,.7),('niche',990),('plant_big',1190,{'foot':300})],['pipe 520'],204)
halls_()
# --- stairwells and fire escapes
t=open(HERE+'stairs.py').read(); exec(t.split("for f_,w_,c_ in((26,")[0])
def well(floor,wall,steel,up_to,down_to,arrive,extra):
    name=f'stairs_{floor}'; w=Room(WIDE,wall,floor+3); w.concrete(wall); w.tiles(40,WIDE-40,'54595c'); s=Scene(); s.rnd=np.random.default_rng(floor+40); down=140 if down_to else 44
    w.box(43,0,200,112,'121419'); w.box(43,60,200,112,w.tone(wall,.34)); w.box(200,60,206,114,'3d434c'); w.box(43,0,200,60,w.tone(wall,.2))
    w.box(DOWN_AT,292,WIDE-40,H,w.tone(wall,.4)); w.box(DOWN_AT,292,WIDE-40,294,'2a2d31')
    for y in(320,352): w.box(DOWN_AT,y,WIDE-40,y+1,w.tone(wall,.3))
    if floor==21: # the line that the water left
        for x in range(43,WIDE-43): w.box(x,244+int(3*np.sin(x/31.)),x+1,284,w.tone(wall,.84))
    a=np.dstack([w.R,np.full((H,WIDE),255,np.uint8)]); fl=Flights(a,'7c8285')
    fl.flight(UP_AT,-1,14,True); fl.rail(UP_AT,0,UP_AT-196,140,steel); fl.rail(UP_AT,0,UP_AT-196,140,steel,front=False)
    n=14 if down==140 else 6
    fl.flight(DOWN_AT,1,n,False); fl.rail(DOWN_AT,0,DOWN_AT+n*TREAD,-n*RISE,steel); fl.rail(DOWN_AT,0,DOWN_AT+n*TREAD,-n*RISE,steel,front=False)
    fl.box(WIDE-40,60,WIDE,H,'191c22'); fl.box(WIDE-43,CR,WIDE-40,H,'3d434c'); fl.box(0,0,40,H,'191c22'); fl.box(40,60,43,H,'3d434c')
    level(s,name,'Stairwell',floor,heights(140,down),up_to,down_to,(END_L,END_R if down_to else 694.0),window_top=139.0,ceiling=20.0,floor_bottom=378.0,city_y=128.0,gloom=.03,reflection=0.0,haze=1.0,lamps_work_by_day=True,power=True,near_things=['pipe 470'])
    s.text('Number',str(floor),520,140,'b8c0c4',9); s.spr('Door','stair_door',402,132)
    s.use('ToHallway','floor_door' if floor==22 else 'room_door',440,200,where=f'Floor {floor}',leads_to=path(f'hall_{floor}_south'),arrive_at=arrive,grab=V(38,80),label_at=V(0,-50)); s.spot('WayIn',440)
    s.spr('Sign','exit_sign',431,112); s.light('Glow',440,119,kind=1,color=Raw('Color(0.12, 0.62, 0.42, 1)'),energy=.62,reach=24.0,needs_power=False)
    s.spr('Lamp1','lamp',332,112); s.light('Lamp1Light',340,114,color=COLD,energy=.65,reach=330.0,flicker={23:.6,22:.4,21:.8,20:.3}[floor])
    s.spr('BulkheadUp','bulkhead',141,67); s.light('BulkheadUpLight',150,76,kind=1,color=COLD,energy=.5,reach=62.0,flicker=.3 if floor%2 else 0.0); s.text('SignUp',str(floor+1),262,150,'79818a',3); s.spot('FromLeft',END_L+3)
    s.spr('BulkheadDown','bulkhead',741,171); s.light('BulkheadDownLight',750,180,kind=1,color=COLD,energy=.5,reach=62.0)
    if down_to: s.text('SignDown',str(floor-1),WIDE-282,150,'79818a',3); s.spot('FromRight',END_R-3)
    extra(s); place(name,None,floor,a,s,fl,None)
def s22(s): s.use('StairHeap','stair_heap',206,0,above=True,is_small=True,mark_at=V(6,230),label_at=V(6,130)); s.litter(300,600,['cup','news','sock']); s.spr('Chair','chair',538,233); s.use('Note1','note',610,190,title='Taped to the door of 22',text='PRIVATE FLOOR\nWe can hear you.\nThere is nothing here for you.\n\n(below, in pencil:)\nmy daughter cleans for you\nplease'); s.scr('Reader',492,204,7,11,'23272e'); s.scr('ReaderLight',494,206,3,3,'b0483c',['needs_power'])
def s21(s): s.litter(300,600,['bottle','rag']); s.spr('Suitcase','suitcase',556,304-size('suitcase')[1],3); s.use('StairHeap','stair_heap',680,0,mark_at=V(6,230),label_at=V(6,130)); s.use('Note1','note',590,190,title='Taped over the arrow down',text='SECURITY FLOOR BELOW\nNO WAY THROUGH\n\nThey came up from the street.\nWe threw down everything we had.\nThe police on 20 are on their own.\nForgive us.'); s.use('LookWater','look_at',330,318,verb='Look at the steps',lines=['Dry now. The line on the wall is as high as my hip.'],grab=V(60,20),label_at=V(0,-60),reach=30.0)
def s20(s):
    s.litter(300,600,['can','paper','news','bag']); s.spr('Rubble1','barricade',706,214); s.spr('Rubble2','rubble',690,316,3); s.spr('Rubble3','rubble',770,322,3); s.spr('Bags','sandbags_short',640,270); s.spr('Barrier','police_barrier',540,264,3)
    s.use('StairHeap','stair_heap',206,0,above=True,mark_at=V(6,230),label_at=V(6,130)); s.text('Security','SECURITY',478,196,'b8c0c4',2)
    s.use('LookDown','look_at',716,270,verb='Look down',lines=['Poured full of concrete, from 20 down. An arm\'s length of police tape sticks out of it.','This version ends here. Floors 20 to 26 are open.'],grab=V(50,60),label_at=V(0,-80),reach=40.0)
def s23(s): s.use('StairHeap','stair_heap',680,0,is_small=True,mark_at=V(6,230),label_at=V(6,130)); s.litter(300,600,['rag','can','paper','bottle']); s.spr('Barrier','barrier',470,268,3); s.spr('Marks','hand_marks',596,206); s.use('Note1','note',590,190,title='Taped to the rail',text='To whoever lives on 22:\nyou shut your door on us.\nNow it stays shut.')
well(23,'6a7278','6f7880','stairs_low','stairs_22','FromStairs',s23)
well(22,'75706a','6f7880','stairs_23','stairs_21','FromStairs',s22); well(21,'66737a','6f7880','stairs_22','stairs_20','FromStairs',s21); well(20,'707a74','6f7880','stairs_21',None,'FromStairs',s20)
fe="def fire_escape(floor,room_):"+t.split("def fire_escape(floor,room_):")[1].split("\nfor f_,w_,c_")[0]
fe=fe.replace("down=floor>24","down=floor in(26,25,22)").replace("up=floor<26","up=floor not in(26,22)").replace("if floor==24: s.use('LookDown'","if floor==21: s.use('LookDown'").replace('The ladder below is gone. Cut, not broken.','Three storeys of it are gone. The bolts came out of the wall with the bricks.').replace('Twenty-three floors. Somebody took the next one away so that nothing could climb up.','And spikes on every ledge of 20, as against pigeons, but as long as my arm. A rope would only put me on them.').replace("if floor==26: s.spr('Chair'","if floor==22: s.litter(330,600,['sock','cup']); s.use('LookUp','look_at',130,200,verb='Look up',lines=['The flight up to 23 is gone. Sawn off, and not in a hurry.'],grab=V(40,60),label_at=V(0,-50))\n    if floor==23: s.use('LookDown','look_at',610,270,verb='Look down',lines=['The flight down to 22 is gone. Somebody sawed it off, clean. It goes on below.'],grab=V(40,60),label_at=V(0,-70))\n    if floor==26: s.spr('Chair'")
exec(fe)
fe=fe.replace("s.use('ClimbIn','escape_window',wx+54,190,where=f'Climb into {room_[4:]}'","s.use('Shutters','look_at',wx+54,190,verb='Look at the shutters',lines=['Steel, and bolted from inside. Somebody up here had money, and time.'],grab=V(56,48),label_at=V(0,-40)) if floor==22 else s.use('ClimbIn','escape_window',wx+54,190,where=f'Climb into {room_[4:]}'")
fe=fe.replace("    b(wx+52,138,wx+55,230,'4e555f')\n","    b(wx+52,138,wx+55,230,'4e555f')\n    if floor==22: [b(wx-2,y,wx+109,y+5,'59636d') or b(wx-2,y,wx+109,y+1,'7f8a94') or b(wx-2,y+5,wx+109,y+6,'2b3138') for y in range(136,232,6)]\n")
# below 21 three storeys have come down, and spikes stand all round the building on the ledge of 20
fe=fe.replace("    fl.rail(x0,0,x1,0,every=14)\n",'''    if floor==21:
        fl.flight(EDGE-20,1,2,False)
        for k,l in((0,34),(9,21),(22,46)): # what is left of the rails hangs down
            for i in range(l): b(EDGE+4+k+i//5,300+i,EDGE+6+k+i//5,301+i,'59636d')
        for x in range(4,EDGE-4,11): # bird spikes
            b(x-1,384,x+3,387,'8b939b')
            for i in range(24): [b(int(x+d*i),384-i,int(x+d*i)+1,385-i,'b9c1c8' if i>16 else '7b858e') for d in(-.35,.1,.45)]
        b(0,387,EDGE,390,'59636d')
    fl.rail(x0,0,x1,0,every=14)
''')
exec(fe)
for f_ in(23,22,21): fire_escape(f_,f'apt_{f_}06')
# --- rooms
I=lambda *a:list(a)
VENTS['mailroom_20']=('blocked',1080.0,130.0)
room('mailroom_20','Mail room',20,1200,'hall_20_south','7c7f72',[
 ('plaster',40,1160,'83867a'),('front',70,{'at':'FromMail','nail':False}),('letter_boxes',160,{'y':150}),('look',234,{'verb':'Look at the letter boxes','lines':['One for every flat from 20 to 26. The one of 2503 has a letter in it with no sender: my name, my door, today.'],'y':196,'grab':V(70,44)}),('sort_table',168,{'foot':300}),('stash',200,{'what':'sorting table','y':276,'holds':I('scrap_metal','batteries'),'reach':30.0}),
 ('lamp',240,{'n':1,'c':COLD}),('parcel_stack',330),('stash',378,{'what':'parcels','y':252,'holds':I('noodles','headphones')}),('parcel_stack',430),('stash',478,{'what':'parcels','y':252,'holds':I('electric_scrap','book')}),('note',540,{'y':186,'title':'Returned mail','text':'2107 moved\n2204 moved\n2301 moved\nAll of them wrote back.\nSame handwriting.'}),
 ('desk_student',580),('stash',628,{'what':'desk drawer','y':278,'holds':I('lockpick','lighter'),'reach':24.0}),('key_cabinet',610,{'y':170}),('office_chair',690,{'foot':312}),('lamp',660,{'n':2,'c':COLD,'f':.5}),('cleaning_cart',750),('stash',778,{'what':'cart','y':262,'holds':I('cloth','cleaner')}),('parts_shelf',830),('stash',878,{'what':'shelf','y':250,'holds':I('spark_plug','slat','scrap_metal')}),('vent',1080,{'y':150}),('boxes',950),('stash',990,{'what':'box','y':276,'holds':I('water','noodles')}),('switch',140,{'lamps':[1,2]})],201,ground='6b6f6c')
# The rooms of the police are made by ../nypd/nypd.py.
# --- outlets, and the sides that inner doors swing to
NAMES_=['mailroom_20']; HALLS_=[f'hall_{f}_{d}' for f in(22,21,20) for d in SIDES]
import re
LIST=lambda ns:'['+','.join(f"G+'scenes/{b}.tscn'" for b in ns)+']'
src=open(HERE+'doors.py').read().replace("glob.glob(G+'scenes/apt_*.tscn')",LIST(NAMES_)); exec(compile(src,'doors','exec'),{'__name__':'__main__','HERE':HERE})
src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and",'for f in '+LIST(NAMES_+HALLS_)+" if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
for n,(wide,d) in DOORS.items(): print(n,wide,d)
