# The four rich apartments of floor 22, each with an upper storey that takes up room on floor 23, and the rooms that serve
# them: two storage closets, maintenance, laundry and vending machines. The halls are in ../floors_20_22/floors_20_22.py.
#   python3 luxury.py && python3 ../floors_20_22/duct_ring.py ../.. 22 23 24
# Written like the flats in flats.py. The rows of these places in scripts/building.gd are put right by this script.
import os,re,sys
HERE=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[0]))),'floors_20_22')+'/'
ONLY=sys.argv[1:]; sys.argv=sys.argv[:1]
exec(open(HERE+'flats.py').read().split("if __name__=='__main__':")[0].replace("wealth(b): return 'large' if b.startswith('apt_26')","wealth(b): return 'large' if b.startswith('apt_2')"))
ROOMY=('apt_2201_up','apt_2202_up','apt_2203_up','apt_2204_up')
AMBER=Raw('Color(1, 0.72, 0.36, 1)'); DAY=Raw('Color(1, 0.9, 0.74, 1)')
ROWS={} # place: what building.gd has to know
FITS={'plaster':lambda p:('plaster',p[1],p[2],p[3]),'paper':lambda p:('paper',p[1],p[2],*p[3:]),'panel':lambda p:('panel',p[1],p[2]),'bath':lambda p:('bath',p[1],p[2],p[3])}
class Lux(F):
    def __init__(s,no,hall,wall,seed,up=False): super().__init__(no,wall,seed,'oak',.03); s.hall,s.up=hall,up; s.name='apt_'+no+('_up' if up else ''); s.stair=0; s.f['door']=0.0; NAMES.setdefault(no,no)
    def front(s): s.x+=40 if s.x>60 else 0; s.P.append(('front',s.x+6,dict(at='From'+s.id,to=s.hall))); s.f['door']=s.x+35.0; s.enter=s.x+35; s.x+=120; return s
    def balcony(s,up=False): s.P.append(('balcony',s.x+8,{'up':up,'pins':3})); s.x+=132; return s
    def stairs(s):
        w=204 if not s.up else 176
        s.P.append(('stairs_in' if not s.up else 'stairs_down',s.x)); s.stair=float(s.x+(12 if not s.up else 20)); s.enter=s.enter or s.x+w-10; s.last=(s.x,w,84,216); s.x+=w+10; return s
    def vent(s,y=150): s.f['vent']=float(s.x+34); s.P.append(('vent',s.x+34,{'y':y})); return s
    def done(s):
        s.close_room(); s.x+=2; W=s.x+44; last=s.paints[-1]; s.paints[-1]=(last[0],last[1],W-40,*last[3:])
        if not s.up: VENTS[s.name]=('tight',s.f['vent'],0.0)
        room(s.name,f'Apartment {s.id}'+(', upstairs' if s.up else ''),22,W,s.name[:-3] if s.up else s.hall,s.wall,[FITS[p[0]](p) for p in s.paints]+s.P,s.seed,s.ground,s.gloom,**({'section':s.hall} if s.up else {}))
        ROWS[s.name]=dict(width=float(W),door=s.f['door'],vent=s.f['vent'],stair=s.stair,closet=s.f['closet'][0] if s.f['closet'] else 0,closet_width=0.0)
        if s.f['closet']: BUILT.append((s.name,s.closet_holds))
        print(s.name,W,s.n,'stashes')
def lux_kitchen(f,up,low,holds): f.kitchen('lux',up,low); f.fridge(*holds,lux=True); return f

def west(): # money: a man who bought every way out, and then the silence of his neighbours
    NAMES['2201']='T. Vandermeer'; f=Lux('2201','hall_22_west','8d8478',401)
    f.paint('panel').light(AMBER,.85).front(); f.put('console',10).st('console','lighter','cigarettes',y=250); f.on('art_big',-2,126); f.put('sculpture',10); f.note('Residents\' agreement','1. The stairs stay locked.\n2. No staff after day one.\n3. Nobody opens for a voice.\n4. Whoever breaks a rule\nis not one of us any more.\nSigned, all four of us.\n(five signatures)',y=180); f.put('shelf_lux',10).st('shelf','book','whisky',y=236); f.split()
    f.paint('plaster','8a8f8c').light(DAY,.95); lux_kitchen(f,['noodles','beans'],['can_opener','jug'],['water','water','beans']); f.put('wine_fridge',10).st('wine fridge','bottle','bottle',y=250); f.go(10).put('island',12).look('Look at the island','Five plates. Four are clean, one is licked clean.',y=236); f.stairs(); f.split()
    f.paint('plaster','938a7c').light(AMBER,.9); f.vent(); f.window(gap=10); f.put('aquarium',10).look('Look at the aquarium','The pump runs on a battery. No fish. Something is written in the algae, from inside.',y=258); f.window(gap=0); f.put('sofa_lux',12,foot=302).st('sofa','lighter','batteries',y=288); f.put('table_lux',10,foot=304); f.tv('tv_lux',12); f.balcony(); f.put('bar',10).st('bar','whisky','whisky','glass_shard',y=256); f.put('globe',8).look('Turn the globe','A pin in every city he owned something in. All of them have been pushed in up to the head.',y=262); f.split()
    f.bath('3a3f58','shower','vanity_lux',holds=['painkillers','disinfectant']); f.done()
    f=Lux('2201','hall_22_west','857c70',402,True)
    f.paint('plaster','8a8174').light(AMBER,.85); f.closet('suit','dress','slacks','trek_pack'); f.stairs(); f.put('art_tall',10,y=140); f.split()
    f.paint('panel').light(WARM,.85); f.put('nightstand_lux',6).st('nightstand','sleeping_pills','watch',y=268); f.window(); f.go(4).bed('king_bed',8); f.put('nightstand_lux',10).st('nightstand','photo','cigarettes',y=268); f.put('wardrobe_lux',10).st('wardrobe','coat','sheet','sheet',y=236); f.split()
    f.paint('plaster','6f757a').light(COLD,.85); f.window(gap=4); f.put('desk_lux',10).laptop(['Building manager|The generator on 22|Mr. Vandermeer, as agreed I took the spark plug out of the machine room. It is in the maintenance room, with the spare parts. Nobody will ride up to you now.','T. Vandermeer|Re: The generator on 22|Good. And the staircase?','Building manager|Re: Re: The generator on 22|No current, no reader, no door. From inside it opens as ever. I would like to be inside.'],['Neighbours|2202 shouts at night. I asked them to stop.\n2203 says it is not them.\n2202 has not made a sound since Monday.']); f.put('office_chair',10,foot=312); f.window(gap=0); f.put('file_cabinet',8).st('file cabinet','book','scrap_metal',y=276); f.put('safe',10).look('Look at the safe','Open. A stack of money, and a note: it does not take money.',y=284); f.put('server_rack',10).look('Look at the screens','Every camera of the floor, once. Now each screen shows this room.',y=236); f.done()
def north(): # a singer behind felt and glass
    NAMES['2202']='G. Vance'; f=Lux('2202','hall_22_north','8a7f86',403)
    f.bath('4a3a4e','tub_free','vanity_lux',holds=['beta_blockers','bandage']); f.split()
    f.paint('paper','8f7f84',16).light(AMBER,.85); f.window(gap=4); f.put('grand_piano',12).look('Look at the piano','The lid has a crack, right where somebody slams it. The low keys are sticky with juice.',y=250); f.note('House rules','1. Nobody leaves the flat.\n2. Nobody yells. ALICE.\n3. The guards are not\nyour servants. KATHRINE.\n4. See rule 1. Dad',y=182,dx=-44); f.window(gap=0); f.put('sofa_lux',12,foot=302).st('sofa','headphones',y=288); f.put('record_player',10).look('Look at the record','A record of the singer who lived here before. Somebody has used it as a coaster.',y=262); f.put('shelf_lux',10).st('shelf','book','photo',y=236); f.balcony(True); f.split()
    f.paint('plaster','857a7f').light(WARM,.9); f.stairs(); f.put('dining_lux',12).st('dining table','matches','mug',y=262); f.vent(); f.put('china_cabinet',10).st('china cabinet','bowl','whisky',y=240); f.split()
    f.paint('plaster','8c8a88').light(DAY,.9).go(30); lux_kitchen(f,['noodles','noodles'],['can_opener','bowl'],['water','beans']); f.put('wine_fridge',8).st('wine fridge','bottle',y=250); f.split(); f.paint('panel').light(AMBER,.8); f.put('console',10).st('console','lockpick','lighter',y=250); f.put('vase',8); f.front(); f.done()
    f=Lux('2202','hall_22_north','867a80',404,True)
    f.bath('4a3a4e','bathtub','vanity_lux',holds=['painkillers','sleeping_pills']); f.split(); f.paint('paper','8d7a80',14).light(AMBER,.85); f.put('nightstand_lux',6).st('nightstand','sleeping_pills','photo',y=268); f.window(); f.go(4).bed('king_bed',8); f.put('nightstand_lux',10); f.put('dresser',10).st('dresser','cloth','sheet',y=262); f.closet('dress','coat','cardigan','sheet'); f.split()
    f.paint('plaster','80767c').light(WARM,.8); f.window(gap=0); f.put('pool_bench',14,foot=300).look('Look at the bench','Two school bags, packed. One with books, one with cookies.',y=262); f.stairs(); f.split()
    f.paint('panel').light(COLD,.7); f.put('clothes_rack_fine',8).st('costumes','suit','dress','cloth',y=240); f.put('clothes_rack',8).st('costumes','coat','cloth',y=240); f.put('sewing_desk',10).st('sewing table','sewing_kit','cloth',y=272); f.note('On the mirror','Dad says a week at most.\nHe said that a week ago.\nI am NOT staying in here.',y=184); f.window(gap=0); f.put('plant_big',6); f.done()
def east(): # a dealer in things that look back
    NAMES['2203']='H. Sørensen'.replace('ø','o'); f=Lux('2203','hall_22_east','9a9a94',405)
    f.paint('plaster','a09e96').light(COLD,.95).front(); f.put('sculpture',16).look('Look at the statue','Stone, taller than me. The dust on its hands is gone.',y=220); f.put('display_case',10).look('Look at the glass case','A row of teeth, by size. Label: found in the elevator shaft, day 2.',y=220); f.put('art_big',10,y=136).look('Look at the painting','A long hall with a red carpet, and a door at the end. It is this hall.',y=170); f.put('display_case',10).st('glass case','watch','lighter',y=236); f.put('sculpture',16); f.vent(); f.put('pool_bench',10,foot=300); f.split()
    f.paint('plaster','8f9592').light(DAY,.95); f.window(gap=4); f.put('sofa_lux',12,foot=302).st('sofa','cigarettes','batteries',y=288); f.window(gap=0); f.put('table_lux',8,foot=304); f.put('lounge_chair',12,foot=301); f.add('fireplace').go(134); f.balcony(); f.stairs(); f.split()
    f.paint('plaster','989890').light(DAY,.9); lux_kitchen(f,['beans','noodles'],['can_opener'],['water','water','bottle']); f.put('island',10).st('island','mug','matches',y=272); f.put('dining_lux',10).look('Look at the table','Set for a sale. The catalogue has one lot: THE GUEST. Sold.',y=246); f.split(); f.bath('2f343c','shower','vanity_lux',holds=['disinfectant','bandage']); f.done()
    f=Lux('2203','hall_22_east','93938c',406,True)
    f.paint('plaster','8f918c').light(COLD,.8); f.window(gap=2); f.put('easel',10).look('Look at the canvas','Wet. It shows somebody on the stairs, from above. My jacket, my bag.',y=230); f.put('crate_parts',10).st('crate','slat','cloth','scrap_metal',y=280); f.put('paintings',10); f.window(gap=0); f.put('work_table',10).st('work table','cloth','cleaner',y=282); f.split()
    f.paint('plaster','96938a').light(WARM,.85); f.stairs(); f.put('sculpture',14); f.closet('suit','coat','slacks','felt_shoes'); f.split()
    f.paint('panel').light(AMBER,.8); f.put('nightstand_lux',6).st('nightstand','painkillers','book',y=268); f.window(); f.go(4).bed('king_bed',8); f.put('nightstand_lux',10); f.put('desk_lux',10).laptop(['Auction house|Lot 40|The mask arrived empty, as you said it would.','H. Sorensen|Re: Lot 40|It was never a mask. Please count your porters.'],['Inventory|22 statues came with me when I moved in.\n23 today.\nI do not dust that one.']); f.put('art_tall',10,y=140); f.split(); f.bath('2f343c','tub_free','vanity_lux',holds=['sleeping_pills','cloth']); f.done()
def south(): # an old hunter who waited for the best trophy
    NAMES['2204']='Gen. A. Whitlock'; f=Lux('2204','hall_22_south','7f7464',407)
    f.bath('3f5a48','tub_free','vanity_lux',holds=['trauma_kit','disinfectant']); f.split(); f.paint('plaster','877c6c').light(DAY,.9); lux_kitchen(f,['beans','mre'],['can_opener','beans'],['water','water','water']); f.put('dining_lux',10).st('dining table','matches',y=262); f.split()
    f.paint('panel').light(AMBER,.85); f.put('trophy',10,y=136).look('Look at the trophies','Boar, stag, bear. The last board is empty, and already has a date on it: today.',y=170) ; f.balcony(); f.window(gap=0); f.put('sofa_lux',10,foot=302).st('sofa','bandage','cigarettes',y=288); f.add('fireplace').go(134); f.vent(); f.put('bar',10).st('bar','whisky','whisky',y=256); f.put('trophy',10,y=136); f.put('display_case',10).st('gun case','bullets_45:6',y=236); f.split()
    f.paint('plaster','80766a').light(WARM,.85); f.stairs(); f.put('bookcase',8).st('bookcase','book','batteries',y=244); f.note('Hunting log','Day 3: it circles the house.\nDay 5: it knows my scent.\nDay 6: I left the balcony\nopen. A good hunter lets\nit think it is hunting.',y=184,dx=62); f.go(40).put('tall_clock',10).look('Look at the clock','Stopped at ten past four, like the others.',y=220); f.front(); f.done()
    f=Lux('2204','hall_22_south','7a7062',408,True)
    f.paint('panel').light(AMBER,.8); f.put('nightstand_lux',6).st('nightstand','painkillers','photo',y=268); f.window(); f.go(4).bed('king_bed',8); f.put('footlocker',10,foot=302).st('footlocker','sleeping_bag','batteries',y=282); f.closet('jacket','coat','cargo','boots'); f.split()
    f.paint('plaster','857b6c').light(WARM,.85); f.put('armchair',10,foot=302).look('Look at the armchair','It faces the stairs. A rug on the seat, worn through at the elbows.',y=262); f.put('trophy',10,y=136); f.stairs(); f.split()
    f.paint('plaster','6f7468').light(COLD,.8); f.window(gap=2); f.put('desk_lux',10).st('desk drawer','lockpick','photo',y=272); f.put('world_map',10,y=136); f.window(gap=0); f.put('treadmill',10); f.put('weights',10); f.split(); f.bath('3f5a48','shower','vanity_lux',holds=['bandage','cloth']); f.done()

# --- the rooms that serve them
VENTS.update({'storage_22_north':('loose',560.0,0),'storage_22_east':('loose',520.0,0),'laundry_22':('tight',760.0,0),'maintenance_22':('tight',900.0,0)})
def plain(name,title,hall,wall,W,parts,seed,ground='565e62'):
    room(name,title,22,W,hall,wall,parts,seed,ground=ground,gloom=.02); ROWS[name]=dict(width=float(W),door=99.0,vent=VENTS[name][1] if name in VENTS else 0,stair=0,closet=0); PLAIN.append(name)
PLAIN=[]
def services():
    ST=lambda x,what,y,*h,r=30.0: ('stash',x,{'what':what,'y':y,'holds':list(h),'reach':r})
    plain('storage_22_north','Storage closet','hall_22_north','7b7468',720,[('front',70,{'at':'FromStoreA','nail':False}),('shelf',160),ST(193,'shelf',240,'cleaner','cloth','batteries'),('shelf',234),ST(267,'shelf',240,'sheet','sheet'),('lamp',330,{'n':1,'c':COLD}),('suitcase',316,{'foot':304}),('boxes',384),ST(412,'box',276,'cloth','book'),('vent',560,{'y':150}),('laundry_bags',450,{'foot':304}),ST(500,'laundry bags',276,'sheet','cloth'),('parcel_stack',566),ST(612,'parcels',252,'noodles','water','whisky'),('note',300,{'y':184,'title':'To all staff','text':'From today nobody of the\nstaff stays on this floor\novernight. The residents\nthank you for eleven years.\nPlease hand in your cards.'}),('switch',144,{'lamps':[1]})],411)
    plain('storage_22_east','Storage closet','hall_22_east','777d80',680,[('front',70,{'at':'FromStoreB','nail':False}),('bike',150,{'foot':302}),('lamp',300,{'n':1,'c':COLD,'f':.4}),('wardrobe_old',270) ,ST(300,'wardrobe',240,'coat','sneakers'),('footlocker',376,{'foot':302}),ST(410,'footlocker',282,'slat','work_gloves',r=24.0),('paintings',360,{'y':140}),('look',408,{'verb':'Look at the pictures','lines':['Taken down from the hall. In all of them the faces have been turned to the wall, one by one.'],'y':170}),('vent',520,{'y':150}),('shelf',564),ST(597,'shelf',240,'scrap_metal','scrap_metal','electric_scrap'),('boxes',476),ST(504,'box',276,'sheet','cloth'),('switch',250,{'lamps':[1]})],412)
    plain('laundry_22','Laundry','hall_22_south','8d9396',960,[('bath',40,920,'3a3f58'),('front',70,{'at':'FromLinen','nail':False}),('laundry_bags',160,{'foot':304}),ST(210,'laundry bags',276,'sheet','sheet','cloth'),('lamp',250,{'n':1,'c':COLD}),('washing',280),('washing',350),('washing',420),('washing',490),('look',453,{'verb':'Look into the third machine','lines':['Full of hair. All of it one length, and all of it wet.'],'y':250,'reach':14.0}),('laundry_basket',566,{'foot':302}),ST(583,'basket',286,'tee_white','sweatpants',r=20.0),('ironing_board',612,{'foot':302}),('vent',760,{'y':150}),('lamp',680,{'n':2,'c':COLD,'f':.5}),('laundry_rack',720,{'foot':302}),ST(760,'rack',250,'sheet','shirt'),('shelf',830),ST(863,'shelf',240,'cleaner','disinfectant','sewing_kit'),('note',690,{'y':184,'title':'Linen, floor 22','text':'2201  two sheets\n2202  two sheets\n2203  two sheets\n2204  two sheets\nNo number, end of the hall:\nnine sheets, knotted. Do not\nask. Wash them.'}),('switch',145,{'lamps':[1,2]})],413,'6b6f72')
    plain('maintenance_22','Maintenance room','hall_22_west','6d7579',1080,[('front',70,{'at':'FromWork','nail':False}),('key_board',160,{'y':168}),('workbench',220),ST(265,'workbench',276,'scrap_metal','screwdriver','electric_scrap'),('lamp',290,{'n':1,'c':COLD}),('tool_wall',318,{'y':150}),('tool_cart',322,{'foot':304}),ST(370,'tool cart',262,'slat','work_gloves'),('note',452,{'y':184,'title':'Machine room, 22','text':'Generator is fine. I was told\nto make it not fine.\nSpark plug: parts shelf, here.\nIt goes back in the day they\nsay please.'}),('split',500),
        ('steel',512,1040),('parts_shelf',560),('stash',608,{'name':'PartsShelf','what':'shelf of parts','y':240,'holds':['spark_plug','electric_scrap'],'reach':34.0,'grab':V(40,50)}),('wall_gauges',670,{'y':150}),('lockers',690,{'foot':300}),ST(728,'lockers',240,'overalls','cloth',r=32.0),('lamp',740,{'n':2,'c':COLD,'f':.5}),('step_ladder',790),('vent',900,{'y':150}),('boiler',850,{'foot':300}),('pump_hose',946,{'foot':306}),('switch',150,{'lamps':[1]}),('switch',530,{'lamps':[2]})],414)
    plain('vending_22','Vending machines','hall_22_west','5f6a70',720,[('front',70,{'at':'FromSnack','nail':False}),('lamp',220,{'n':1,'c':COLD,'f':.3}),('pool_bench',150,{'foot':300}),('vending',280),('vending',368),('vending',456),
        ('look',320,{'verb':'Look at the machine','lines':['Champagne in little cans. Sold out. The price was left at zero for residents.'],'y':220,'reach':30.0}),('stash',408,{'name':'Snacks','what':'tray of the machine','y':268,'holds':['noodles','can'],'reach':28.0}),('machine',496,{'y':212}),('trash',560,{}),('note',612,{'y':184,'title':'On the last machine','text':'A7 gives two.\nB2 gives nothing.\nDo not press C9 again.\nIt says thank you\nin my voice.'}),('switch',145,{'lamps':[1]})],415,'5c5f62')

# --- everything
machine_=room
APARTMENTS={'2201':west,'2202':north,'2203':east,'2204':south}
for no,make in APARTMENTS.items():
    if not ONLY or no in ONLY: make()
if not ONLY or 'services' in ONLY: services()
names=[n for n in ROWS]
src=open(HERE+'doors.py').read().replace("glob.glob(G+'scenes/apt_*.tscn')",'['+','.join(f"G+'scenes/{b}.tscn'" for b in names)+']').replace('WIDE=58;',"TOPS['desk_lux']=TOPS.get('desk_lux',38.0); WIDE=58;",1); exec(compile(src,'doors','exec'),{'__name__':'__main__','HERE':HERE})
for b,holds in BUILT: ROWS[b]['closet_width']=closet_of(b,holds)
src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and",'for f in ['+','.join(f"G+'scenes/{b}.tscn'" for b in names)+"] if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
# --- what the building has to know
path_=G+'scripts/building.gd'; t=open(path_).read()
def row(table,key,line):
    global t
    a=t.index('static var '+table+' '); b=t.index('\n}\n',a); part=t[a:b]; at=re.search(rf'^\t"{key}": .*$',part,re.M)
    t=t[:a]+(part.replace(at[0],line) if at else part.rstrip('\n')+'\n'+line)+t[b:]
for n,r in ROWS.items():
    row('WIDTHS',n,f'\t"{n}": {r["width"]},')
    if n.endswith('_up'): t=re.sub(rf'"{n}": \["{n[:-3]}", [\d.]+, [\d.]+\]',f'"{n}": ["{n[:-3]}", {ROWS[n[:-3]]["stair"]}, {r["stair"]}]',t)
    else: t=re.sub(rf'("{n}": \["\w+", "\w+", [\d.]+, )[\d.]+',lambda m:m[1]+str(r['door']),t)
    if r['vent']: t=re.sub(rf'("{n}": \["\w+", )[\d.]+(, [\d.]+\])',lambda m:m[1]+str(r['vent'])+m[2],t)
    if r['closet']: row('CLOSETS',n+'_closet',f'\t"{n}_closet": ["{n}", {r["closet"]}, 76.0],'); row('CLOSET_WIDTHS',n+'_closet',f'\t"{n}_closet": {r["closet_width"]},')
open(path_,'w').write(t)
