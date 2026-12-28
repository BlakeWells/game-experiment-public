# The base of the NYPD on floor 20: checkpoint_20 (waiting area, office, stairs), and behind doors in its back wall the control
# room (cctv_20), the cells (cells_20, which have a door to the hall as well), storage and armory (ready_20) and the room for the
# dead (morgue_20). Upstairs checkpoint_20_up, where they
# eat, with doors to the crew's bunks (barracks_20), to those of whoever they took in (guests_20) and to a washroom (wash_20).
#   python3 source_art/nypd/nypd.py
# It writes both scenes, their walls and the furniture that only stands here. The tables in building.gd are written by hand and
# have to fit: WIDTHS, ROOMS, UPSTAIRS, VENTS and NYPD.
import os,sys; HERE=os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[0])))+'/floors_20_22/'
exec(open(HERE+'rooms.py').read()); exec(open(HERE+'../cctv/watching.py').read())
from PIL import ImageDraw
def art(n,w,h,f): i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); f(lambda x0,y0,x1,y1,c:d.rectangle([x0,y0,x1-1,y1-1],fill='#'+c)); i.save(O+n+'.png')
DARK,STEEL,MID,LIGHT,PALE='2b3138','3b444d','59636d','7f8a94','a9b2b8'
NAVY,BLUE,SKY='263b5c','35568a','5377ad'

# --- what stands in it ---------------------------------------------------------------------------------------------------------
def steel_bunk(sheets):
    def f(b):
        for y,made in((26,2),(80,sheets)): # upper one, lower one: pillows at the right
            b(4,y+6,158,y+12,MID); b(4,y+6,158,y+7,LIGHT); b(4,y+11,158,y+12,DARK)
            b(6,y-3,156,y+6,'b9beb9' if made>=1 else '8b8f86'); b(6,y-3,156,y-2,'d6dad5' if made>=1 else 'a2a69c'); b(6,y+5,156,y+6,'8d938f' if made>=1 else '6f736b')
            if made>=1: b(120,y-9,152,y-3,'d6dad5'); b(120,y-9,152,y-8,'eceeea'); b(120,y-4,152,y-3,'a5aba6')
            if made>=2: b(6,y-6,112,y+7,BLUE); b(6,y-6,112,y-5,SKY); b(6,y+5,112,y+7,NAVY); b(98,y-6,112,y+7,'8f9aa4'); b(98,y-6,112,y-5,'b9c1c8')
        for x in(0,156): b(x,0,x+6,121,MID); b(x,0,x+1,121,LIGHT); b(x+5,0,x+6,121,STEEL); b(x-1,0,x+7,3,LIGHT); b(x-1,118,x+7,121,DARK)
        b(6,8,156,11,MID); b(6,8,156,9,LIGHT)
        for x in(18,34): b(x,8,x+2,118,LIGHT)
        for y in(44,58,100,112): b(18,y,36,y+2,LIGHT); b(18,y+2,36,y+3,STEEL)
    return f
for k,n in((2,''),(1,'_bare1'),(0,'_bare2')): art('steel_bunk'+n,162,121,steel_bunk(k))
def supply_shelf(b): # what they live on: meals, water, first aid
    for x in(0,118): b(x,0,x+6,132,MID); b(x,0,x+1,132,LIGHT); b(x+5,0,x+6,132,STEEL)
    for y in(34,66,98,126): b(0,y,124,y+4,MID); b(0,y,124,y+1,LIGHT); b(0,y+3,124,y+4,STEEL)
    for x in(8,32,56,86): # cartons of meals
        b(x,14,x+22,34,'8a7a55'); b(x,14,x+22,15,'a99a72'); b(x+10,14,x+12,34,'73653f'); b(x+3,22,x+9,28,'cfcabb')
    b(60,2,82,14,'8a7a55'); b(60,2,82,3,'a99a72'); b(70,2,72,14,'73653f')
    for x in range(9,112,9): # bottles of water
        if x in(63,90): continue
        b(x,48,x+7,66,'6f95ab'); b(x,48,x+1,66,'9dbccb'); b(x+2,44,x+5,48,'c9d3d6'); b(x,55,x+7,59,'c9d3d6')
    for x,y in((9,84),(35,84),(61,84),(88,84),(22,71),(48,71)): # first aid
        b(x,y,x+24,y+13,'d6d5cf'); b(x,y,x+24,y+1,'eceae4'); b(x,y+12,x+24,y+13,'a3a49f'); b(x+11,y+3,x+13,y+10,'a83a34'); b(x+8,y+5,x+16,y+8,'a83a34')
    b(8,106,42,126,'4e5b52'); b(8,106,42,107,'6d7c71'); b(20,114,30,118,'c7b98a'); b(48,110,76,126,'6a5a48'); b(48,110,76,111,'8a7862'); b(82,102,112,126,STEEL); b(82,102,112,103,LIGHT); b(94,102,100,105,DARK)
art('supply_shelf',124,132,supply_shelf)
def chief_desk(b): # with a lamp, a tray full of paper and a cup
    b(0,28,140,34,'7a6350'); b(0,28,140,29,'9c8269'); b(0,33,140,34,'53412f')
    b(4,34,136,80,'5f4b3b'); b(4,34,136,35,'473627'); b(46,40,94,74,'6c5644'); b(46,40,94,41,'7f6853')
    for y in(38,52,66): [b(x,y,x+34,y+11,'6c5644') or b(x,y,x+34,y+1,'86705a') or b(x+13,y+5,x+21,y+7,'c4ab6c') for x in(8,98)]
    b(2,80,138,84,'3a2c20')
    b(56,46,84,68,NAVY); b(58,48,82,66,BLUE); b(66,51,74,61,'c4ab6c'); b(68,61,72,64,'c4ab6c') # the shield on its front
    b(12,25,30,28,DARK); b(20,10,22,25,'8a7a45'); b(8,4,34,11,'2f5a46'); b(8,4,34,5,'4c8267'); b(10,11,32,12,'d9d49a')
    for i,(y,c) in enumerate(((25,'c9ccc6'),(22,'d6d5cf'),(19,'bdbfbd'))): b(44+i,y,72+i,y+2,c)
    b(43,17,76,18,MID); b(43,27,76,28,MID); b(84,20,92,28,'8d949b'); b(92,22,94,26,'8d949b'); b(84,20,92,21,'b9beb9'); b(102,24,130,28,'c9ccc6'); b(104,25,122,26,'8d949b'); b(112,20,134,24,'35568a'); b(112,20,134,21,SKY)
art('chief_desk',140,84,chief_desk)
def cell_bench(b): # a slab of steel on the wall, a thin mat on it
    b(0,8,160,13,LIGHT); b(0,8,160,9,PALE); b(0,12,160,13,STEEL)
    for x in(14,140): b(x,13,x+6,40,MID); b(x,13,x+1,40,LIGHT); [b(x+k-6,13+k,x+k,14+k,MID) for k in range(0,7)]
    b(4,2,150,8,'4f6458'); b(4,2,150,3,'6c8475'); b(4,7,150,8,'394a41'); b(122,0,148,3,'6c8475')
    for x in range(26,120,24): b(x,2,x+1,8,'42554b')
art('cell_bench',160,40,cell_bench)
def cell_toilet(b): # basin and bowl in one piece of steel
    b(2,0,34,40,MID); b(2,0,34,1,PALE); b(2,0,3,40,LIGHT); b(33,0,34,40,STEEL); b(0,2,38,8,LIGHT); b(0,2,38,3,PALE); b(6,3,30,6,STEEL); b(17,0,20,3,PALE); b(14,16,22,20,STEEL)
    b(4,40,40,50,LIGHT); b(4,40,40,41,PALE); b(8,42,36,45,DARK); b(8,50,34,66,MID); b(8,50,9,66,LIGHT); b(11,66,31,72,MID); b(9,70,33,72,STEEL)
art('cell_toilet',42,72,cell_toilet)
TILE,JOINT,WET='6d7a80','56636a','7d8b91'
def police_shower(b): # an open stall of tiles between two sheets of steel, with a rail for the curtain
    b(0,10,90,158,TILE)
    for i,y in enumerate(range(10,158,12)):
        b(6,y,84,y+1,JOINT); [b(x,y,x+1,y+12,JOINT) for x in range(6+(i%2)*9,84,18)]
    for x,y in((25,35),(61,71),(43,107),(16,119),(52,131)): b(x,y,x+17,y+11,WET)
    b(6,146,84,158,'5b676d'); b(6,10,84,14,'46525a')
    b(22,22,24,104,PALE); b(24,22,25,104,MID); b(22,22,40,24,PALE); b(22,24,40,25,MID); b(37,25,44,28,LIGHT); b(35,28,46,30,PALE); b(35,30,46,31,STEEL) # pipe and head
    b(17,96,30,101,LIGHT); b(17,96,30,97,PALE); b(17,100,30,101,STEEL); b(19,102,22,105,'a83a34'); b(26,102,29,105,SKY)
    b(52,88,70,91,LIGHT); b(52,88,70,89,PALE); b(54,83,62,88,'c9ccc6'); b(54,83,62,84,'eceeea') # soap
    b(0,158,90,166,'8d949b'); b(0,158,90,159,PALE); b(0,164,90,166,DARK); b(38,160,52,162,DARK) # tray and drain
    for x in(0,84): b(x,0,x+6,166,LIGHT); b(x,0,x+1,166,PALE); b(x+5,0,x+6,166,STEEL)
    b(0,0,90,3,PALE); b(0,3,90,4,STEEL)
def cloth(b,x0,x1,folds): # the curtain: navy, with a white hem and rings
    b(x0,8,x1,150,NAVY)
    for x in range(x0,x1,folds): b(x,8,x+2,150,BLUE); x+folds<=x1 and b(x+folds-2,8,x+folds,150,'1b2a42'); b(x+1,4,x+3,8,PALE)
    b(x0,142,x1,144,'8f9aa4'); b(x0,149,x1,150,'1b2a42')
art('police_shower',90,166,lambda b:(police_shower(b),cloth(b,68,84,4)))
art('shower_curtain',78,166,lambda b:cloth(b,0,78,8))
def toilet_stalls(b): # two of them, the doors open
    b(0,0,140,3,PALE); b(0,3,140,5,STEEL)
    for x in(0,67,134):
        b(x,0,x+6,152,MID); b(x,0,x+1,152,LIGHT); b(x+5,0,x+6,152,STEEL); b(x+1,152,x+5,160,DARK)
    for x in(6,73):
        b(x,5,x+61,140,'7b898c'); b(x,5,x+61,9,'5a6669'); [b(x,y,x+61,y+1,'6b787b') for y in range(18,140,12)]
        b(x,12,x+11,144,'566f86'); b(x,12,x+1,144,'7b93a8'); b(x+10,12,x+11,144,'33475a'); b(x+7,80,x+9,86,PALE) # the door, swung inwards
        b(x+49,74,x+58,83,'d6d5cf'); b(x+49,74,x+58,75,'eceeea'); b(x+52,77,x+55,80,'8d949b')
art('toilet_stalls',140,160,toilet_stalls)
def towel_hooks(b):
    b(0,0,46,4,LIGHT); b(0,0,46,1,PALE); b(0,3,46,4,STEEL)
    for x,h,c,d in((3,44,'b9beb9','8d938f'),(18,38,BLUE,NAVY),(33,46,'a8adaa','7d8380')): b(x+4,4,x+6,7,DARK); b(x,7,x+11,h,c); b(x+8,7,x+11,h,d); b(x,h-6,x+11,h-4,d)
art('towel_hooks',46,48,towel_hooks)
def paper_list(b): b(0,0,24,34,'cfcabb'); b(0,0,24,1,'eae6d8'); b(9,-1,15,3,MID); [b(3,y,14,y+1,'6a6a66') or b(17,y,21,y+1,'8a4a44') for y in range(7,31,4)]
art('paper_list',24,34,paper_list)
WASHES['police_shower']=(0,40)
def cold_rack(b): # four trays of steel, two of them taken
    for x in(0,164): b(x,0,x+6,128,MID); b(x,0,x+1,128,LIGHT); b(x+5,0,x+6,128,STEEL)
    for y in(28,60,92,122): b(4,y,166,y+4,LIGHT); b(4,y,166,y+1,PALE); b(4,y+3,166,y+4,STEEL)
    for x,y in((6,60),(8,122)): # whoever lies there, in a bag: the feet, the legs, the chest and the head
        T=[4,7,10,12,12,11,11,11,12,12,13,13,14,14,15,16,17,17,18,18,18,18,17,16,14,12,13,14,14,13,11,8]
        for i,h in enumerate(T): X=x+i*5; b(X,y-h,X+5,y,'343d38'); b(X,y-h,X+5,y-h+1,'5b675f'); b(X,y-3,X+5,y,'252c28'); i%4==1 and b(X+2,y-h+3,X+3,y-3,'2b332f')
        b(x+10,y-7,x+150,y-6,'8a938d'); b(x+144,y-9,x+148,y-5,'c9ccc6') # the zip
        b(x-1,y-4,x+7,y+7,'cfc6a4'); b(x-1,y-4,x+7,y-3,'e6dfc4'); b(x+1,y,x+5,y+1,'6a6a66'); b(x+1,y+3,x+5,y+4,'6a6a66') # the tag
    b(10,24,60,28,'b9beb9'); b(10,24,60,25,'d6dad5') # folded sheets
art('cold_rack',170,128,cold_rack)
def gurney(b): # a stretcher on wheels, with a strap and a stain
    b(4,10,132,16,'6e7a80'); b(4,10,132,11,'98a4aa'); b(4,15,132,16,'475157'); b(0,16,136,19,LIGHT); b(0,16,136,17,PALE)
    b(96,8,98,19,DARK); b(40,8,42,19,DARK); b(58,10,82,13,'5b3a38'); b(64,13,76,15,'4e3230'); b(2,4,4,16,MID); b(132,4,134,16,MID)
    for i in range(34): b(24+i*2,19+i,27+i*2,20+i,MID); b(109-i*2,19+i,112-i*2,20+i,LIGHT)
    b(18,52,118,54,STEEL)
    for x in(18,112): b(x-2,54,x+8,62,DARK); b(x+1,57,x+5,60,LIGHT)
art('gurney',136,62,gurney)
def steel_sink(b):
    b(0,18,72,26,LIGHT); b(0,18,72,19,PALE); b(0,25,72,26,STEEL); b(10,20,46,24,DARK); b(2,26,70,30,MID)
    for x in(4,62): b(x,26,x+5,80,MID); b(x,26,x+1,80,LIGHT); b(x+4,26,x+5,80,STEEL)
    b(4,62,67,66,LIGHT); b(4,65,67,66,STEEL); b(26,0,29,18,PALE); b(26,0,40,3,PALE); b(38,3,40,8,LIGHT); b(12,48,24,62,'b9beb9'); b(12,48,24,50,'8a4a44'); b(28,52,56,62,'d6d5cf'); b(28,52,56,53,'eceae4')
art('steel_sink',72,80,steel_sink)
def cooler_fan(b): # what keeps it cold in there
    b(0,0,96,36,'8d979c'); b(0,0,96,2,'b7c0c4'); b(0,34,96,36,'4f585d'); b(4,6,60,30,DARK); [b(4,y,60,y+1,'5f6a70') for y in range(9,30,3)]
    b(66,8,90,14,'b7c0c4'); b(68,18,72,20,'7fc98a'); b(66,24,90,26,'5f6a70')
    for x,h in((14,7),(22,4),(30,9),(46,5)): b(x,36,x+2,36+h,'c4d6dc') # ice
art('cooler_fan',96,46,cooler_fan)
def height_chart(b):
    b(0,0,64,132,'b9beb9'); b(0,0,64,1,'d6dad5'); b(0,131,64,132,'8d938f')
    for i,y in enumerate(range(8,130,10)): b(0,y,64,y+(2 if i%3==0 else 1),'2b3138' if i%3==0 else '8d949b')
    for i,y in enumerate(range(8,130,30)): b(4,y+4,8,y+9,'2b3138'); b(56,y+4,60,y+9,'2b3138')
    b(18,38,46,132,'a9aea8') # where so many backs have leaned
    for y in range(38,130,10): b(18,y,46,y+1,'7f868c')
art('height_chart',64,132,height_chart)
def nypd_flag(b):
    b(0,0,72,3,'8a7a45'); b(0,0,72,1,'c4ab6c'); b(3,3,69,84,NAVY); b(3,3,69,4,SKY); [b(3+i*22,84,3+i*22+21,84+4,NAVY) for i in range(3)]
    S=[(26,14),(24,15),(22,17),(21,19),(20,22),(20,34),(21,39),(23,44),(26,48),(30,52),(34,55)] # the edge of a shield, half of it
    for (x,y),(x2,y2) in zip(S,S[1:]): [b(round(x+(x2-x)*(k-y)/(y2-y)),k,72-round(x+(x2-x)*(k-y)/(y2-y)),k+1,'c4ab6c') for k in range(y,y2)]
    for (x,y),(x2,y2) in zip(S[1:],S[2:-1]): [b(round(x+(x2-x)*(k-y)/(y2-y))+3,k,69-round(x+(x2-x)*(k-y)/(y2-y)),k+1,BLUE) for k in range(y+2,y2)]
    for y,h in((22,1),(23,1),(24,2),(25,2),(26,3),(27,10),(28,9),(29,7),(30,6),(31,5),(32,5),(33,6),(34,6),(35,7),(36,7)): b(36-h,y,36+h,y+1,'e0cb8c') # a star
    b(34,34,38,37,BLUE); b(28,42,44,44,'e0cb8c')
    T={'N':'101111111111101','Y':'101101010010010','P':'111101111100100','D':'110101101101110'}
    for k,ch in enumerate('NYPD'): [b(13+k*12+i%3*3,62+i//3*3,16+k*12+i%3*3,65+i//3*3,'d6d5cf') for i,on in enumerate(T[ch]) if on=='1']
art('nypd_flag',72,88,nypd_flag)
def tallies(b):
    for k in range(5):
        x,y=(k%3)*20,(k//3)*15
        for i in range(4): b(x+i*4,y+i%2,x+i*4+1,y+10+i%2,'b6bab8')
        if k<4: [b(x-1+i,y+9-i//2,x+i,y+10-i//2,'b6bab8') for i in range(16)]
art('tallies',60,27,tallies)
def block_door(b): # steel, with a small barred window
    b(0,0,58,147,'4a545d'); b(0,0,58,2,LIGHT); b(0,0,2,147,MID); b(56,0,58,147,DARK); b(14,22,44,48,DARK); b(16,24,42,46,'11161a')
    for x in(20,27,34): b(x,22,x+2,48,LIGHT)
    b(6,70,52,72,STEEL); b(6,100,52,102,STEEL); b(42,78,52,92,MID); b(44,84,51,86,PALE); b(6,132,52,143,STEEL)
    for y in(12,64,124): b(0,y,4,y+10,LIGHT)
art('block_door',58,147,block_door)
def gear_cases(b): # two hard cases, one open on top: three legs, a lens and small white boxes in black foam
    for y,h in((40,28),(14,26)):
        b(0,y,60,y+h,DARK); b(0,y,60,y+1,MID); b(0,y+h-1,60,y+h,'1c2025'); b(2,y+h//2,58,y+h//2+1,'1c2025')
        for x in(8,46): b(x,y+h//2-3,x+6,y+h//2+4,LIGHT); b(x,y+h//2-3,x+6,y+h//2-2,PALE)
        b(24,y+h//2+2,36,y+h//2+5,MID)
    b(0,14,60,18,'16191d'); b(2,2,58,14,'22272d'); b(2,2,58,3,MID); b(6,5,54,12,'16191d') # the lid
    b(8,11,26,14,MID); b(10,9,24,11,LIGHT); b(30,10,36,14,'d6d5cf'); b(39,10,45,14,'d6d5cf'); b(48,10,54,14,'d6d5cf'); b(33,12,34,13,'c4694f')
    b(12,46,48,50,'c4ab6c'); b(12,49,48,50,'8a7a45')
art('gear_cases',60,68,gear_cases)
def cell_front(w):
    def f(b): # the bars between us and whoever sits in there
        for x in range(8,w,22): b(x,0,x+3,238,'565f67'); b(x,0,x+1,238,LIGHT); b(x+2,0,x+3,238,DARK)
        for y in(26,120,206): b(0,y,w,y+4,MID); b(0,y,w,y+1,LIGHT); b(0,y+3,w,y+4,DARK)
        b(0,0,w,4,STEEL); b(0,234,w,238,STEEL); b(0,234,w,235,MID)
    return f
CELL=350
art('cell_front',CELL,238,cell_front(CELL))

# --- the rooms -------------------------------------------------------------------------------------------------------------------
I=lambda *a:list(a)
camera=lambda name:dict(name='Camera1' if name!='Police office' else 'Camera2',script='wall_camera',y=112,camera_name=name)
VENTS['checkpoint_20']=('blocked',1540.0,150.0)
room('checkpoint_20','NYPD base',20,2060,'hall_20_north','6a747c',[
 # the waiting area, as the first crew left it
 ('plaster',40,640,'6f7a83'),('front',70,{'at':'FromNYPD'}),('pool_bench',150,{'foot':300}),('pool_bench',262,{'foot':300}),('look',258,{'verb':'Look at the benches','lines':['Where people had to wait. Somebody has scratched names into the wood, and tallies behind the names.'],'y':270,'grab':V(80,24)}),('note',206,{'y':182,'title':'Rules for waiting','text':'1. Stay seated.\n2. Keep your hands visible.\n3. Have your ID ready.\nIf you do not live here,\nyou wait in the back.\n\nOfficer N. Kowalski'}),('lamp',260,{'n':1,'c':COLD}),('thing',400,camera('Police waiting area')),('thing',336,{'name':'SightingMap','script':'sighting_map','y':176}),
 ('guard_desk',400),('stash',430,{'what':'desk drawer','y':276,'holds':I('batteries','cigarettes'),'reach':26.0}),('look',490,{'verb':'Look at the screens','lines':['One picture for whoever sits here. The rest of the screens are in the control room, behind the office.'],'y':226}),('office_chair',548,{'foot':312}),('radio_charger',556,{'y':176}),('lamp',500,{'n':2,'c':COLD}),('split',640),
 # the office: what they took from people, the way to the cells, her desk, the radio
 ('steel',652,1400),('evidence_locker',690,{'foot':300}),('stash',738,{'name':'Evidence','what':'evidence locker','y':240,'holds':I(),'reach':34.0,'grab':V(46,56)}),('leaf',850,{'name':'ToCameras','script':'card_door','more':{'shuts_itself':True},'where':'Control room','to':'cctv_20','at':'FromBase','spot':'FromCameras','look':'block_door'}),('text',920,('CAMERAS',166,'b8c0c4',1)),
 ('leaf',964,{'name':'ToCells','script':'card_door','more':{'shuts_itself':True},'where':'Holding cells','to':'cells_20','at':'FromBase','spot':'FromCells','look':'block_door'}),('text',1034,('CELLS',166,'b8c0c4',1)),('lamp',850,{'n':3,'c':COLD}),
 ('rota_board',1070,{'y':140}),('look',1120,{'verb':'Read the board','lines':['Three names and seven days. Kowalski runs the base. Delgado and Boyd go out.','Under it: NOBODY GOES OUT ALONE. Underlined twice.'],'y':172,'grab':V(50,32)}),('chief_desk',1052,{'foot':300}),('stash',1080,{'name':'DeskDrawer','what':'desk drawer','y':262,'holds':I('penlight'),'reach':24.0}),('office_chair',1196,{'foot':312,'flip':True}),('nypd_flag',1204,{'y':128}),
 ('thing',1280,camera('Police office')),('map_wall',1306,{'y':150}),('radio_desk',1296,{'foot':300}),('office_chair',1264,{'foot':312}),('spot',1336,'TwoWayRadio'),('note',1384,{'y':186,'title':'Radio log','text':'19:10 lobby answers\n19:40 lobby answers\n20:10 lobby answers, but asks\nhow many of us there are\n20:15 lift to lobby welded'}),
 ('lamp',1220,{'n':4,'c':WARM,'e':.9}),('split',1400),
 # the stairs up, a window, and the doors to the storage and to where the dead lie
 ('steel',1412,2020),('leaf',1436,{'name':'ToReady','where':'Storage and armory','to':'ready_20','at':'FromBase','spot':'FromReady','look':'block_door'}),('text',1446,('ARMORY',130,'b8c0c4',1)),('vent',1540,{'y':150}),
 ('open_window',1590),('stairs_in',1720),('note',1932,{'y':186,'title':'House rules','text':'Upstairs is for sleeping.\nBoots off. Voices down.\nOne of us is always awake,\nand that one is down here.\n\nN. K.'}),
 ('leaf',1950,{'name':'ToCold','where':'Cold room','to':'morgue_20','at':'FromBase','spot':'FromCold','look':'block_door'}),('text',1967,('COLD',130,'b8c0c4',1)),
 ('lamp',1500,{'n':5,'c':COLD}),('lamp',1890,{'n':6,'c':WARM,'e':.85}),
 ('switch',146,{'lamps':[1,2]}),('switch',1380,{'lamps':[3,4]}),('switch',1700,{'lamps':[5,6]})],202,ground='565e62',gloom=.02)
# Behind it: everything they live on, the guns, and where they get ready before they go out.
room('ready_20','NYPD storage',20,1460,'hall_20_north','68727a',[
 ('steel',40,880),('plaster',880,1420,'68727a'),('leaf',100,{'name':'ToBase','where':'Back to the office','to':'checkpoint_20','at':'FromReady','spot':'FromBase','look':'block_door'}),
 ('supply_shelf',214,{'foot':300}),('stash',276,{'name':'Storage','what':'storage shelf','y':236,'holds':I(),'reach':34.0,'grab':V(60,60)}),('supply_shelf',350,{'foot':300,'flip':True}),('stash',412,{'name':'Storage2','what':'storage shelf','y':236,'holds':I(),'reach':34.0,'grab':V(60,60)}),
 ('supply_crates',490,{'foot':302}),('stash',534,{'name':'Crates','what':'crates','y':272,'holds':I('water','mre'),'reach':30.0}),('gun_safe',604),('look',629,{'verb':'Look at the gun safe','lines':['Locked. There is a list on its door: every shell they have, and every one they have fired.'],'y':246}),
 ('police_rack',674),('stash',720,{'name':'GearRack','what':'gear rack','y':240,'holds':I('bandage'),'reach':30.0,'grab':V(40,50)}),('shield_rack',780,{'foot':300}),
 ('case_board',924,{'y':146}),('look',966,{'verb':'Look at the board','lines':['Every flat they went through, crossed out one by one. Most of 20 is crossed out.'],'y':176,'grab':V(50,28)}),('pool_bench',890,{'foot':300}),('pool_bench',1004,{'foot':300}),
 ('lockers',1126),('stash',1164,{'name':'Locker','what':'locker','y':240,'holds':I('sheet','matches'),'reach':28.0,'grab':V(34,52)}),
 ('work_table',1218,{'foot':300}),('stash',1274,{'name':'Bench','what':'workbench','y':258,'holds':I('batteries','electric_scrap'),'reach':28.0}),('footlocker',1322,{'foot':312}),('stash',1362,{'name':'Footlocker','what':'footlocker','y':292,'holds':I('book'),'reach':20.0}),
 ('lamp',344,{'n':1,'c':COLD}),('lamp',720,{'n':2,'c':COLD,'e':.8}),('lamp',1150,{'n':3,'c':WARM,'e':.85}),('switch',176,{'lamps':[1,2,3]})],209,ground='4f575b',gloom=.03)
# Where they carry whoever died on their floor, in a bag. It stays cold in there, and the door is thick. See Undertaking.
room('morgue_20','NYPD cold room',20,1060,'hall_20_north','56646b',[
 ('bath',40,1020,'46555d'),('leaf',100,{'name':'ToBase','where':'Out','to':'checkpoint_20','at':'FromCold','spot':'FromBase','look':'block_door'}),('note',192,{'y':186,'title':'On the inside of the door','text':'Bag. Name. Time.\nIf there is no name, write\nwhat they were wearing.\nCount them every night.\n\nIf the number is wrong,\nlock this door and wake me.\n\nN. K.'}),
 ('cold_rack',236,{'foot':300}),('look',321,{'verb':'Look at the rack','lines':['Four trays. Two are taken. The tags say names, a floor and an hour.'],'y':236,'grab':V(80,56)}),('cold_rack',430,{'foot':300,'flip':True}),
 ('gurney',636,{'foot':302}),('look',704,{'verb':'Look at the stretcher','lines':['Wiped down. Not well.'],'y':262,'grab':V(60,24)}),('paper_list',796,{'y':176}),('look',808,{'verb':'Read the list','lines':['Names, floors, hours. Four lines only say "unknown". Next to one of them: "moved?"'],'y':194,'grab':V(16,22)}),
 ('cooler_fan',620,{'y':126}),('steel_sink',862,{'foot':300}),('stash',896,{'name':'Shelf','what':'shelf','y':280,'holds':I('disinfectant','sheet','sheet'),'reach':26.0}),
 ('lamp',330,{'n':1,'c':COLD,'e':.65}),('lamp',800,{'n':2,'c':COLD,'e':.6,'f':.25}),('switch',176,{'lamps':[1,2]})],213,ground='4a5559',gloom=.02)
# Upstairs: where they eat, and the doors to the rooms where they sleep.
room('checkpoint_20_up','NYPD upstairs',20,1120,'checkpoint_20','6d757b',[
 ('plaster',40,640,'717a80'),('stairs_down',84),('bin',590),('steel_counter',300,{'foot':300}),('microwave',330,{'y':204}),('stash',352,{'name':'Counter','what':'counter','y':264,'holds':I('matches'),'reach':26.0}),('dining_small',476,{'foot':302}),('look',532,{'verb':'Look at the table','lines':['A deck of cards, dealt for three. Nobody has picked theirs up.'],'y':240,'grab':V(44,26)}),
 ('thing',420,camera('Police kitchen')),('lamp',200,{'n':1,'c':COLD,'e':.9}),('lamp',520,{'n':2,'c':WARM,'e':.9}),('split',640),
 ('plaster',652,1080,'68727a'),*[x for k,(n,to,where,words) in enumerate((('ToCrew','barracks_20','Crew','CREW'),('ToGuests','guests_20','Guests','GUESTS'),('ToWash','wash_20','Washroom','WASH'))) for x in (('leaf',700+k*130,{'name':n,'where':where,'to':to,'at':'FromLanding','spot':'From'+n[2:]}),('text',712+k*130,(words,130,'b8c0c4',1)))],
 ('lamp',860,{'n':3,'c':WARM,'e':.8}),('switch',282,{'lamps':[1,2]}),('switch',790,{'lamps':[3]})],204,ground='565e62',gloom=.03,section='hall_20_north')
back=lambda spot,x=100:('leaf',x,{'name':'ToLanding','where':'Out','to':'checkpoint_20_up','at':spot,'spot':'FromLanding'})
room('barracks_20','NYPD barracks',20,960,'hall_20_north','68727a',[
 ('plaster',40,920,'68727a'),back('FromCrew'),('bed',222,{'k':'steel_bunk'}),('bed',398,{'k':'steel_bunk'}),('bed',574,{'k':'steel_bunk'}),
 ('lockers',760),('stash',798,{'name':'CrewLocker','what':'locker','y':240,'holds':I('cigarettes'),'reach':28.0,'grab':V(34,52)}),('look',870,{'verb':'Look at the photos','lines':['Taped to the wall: a dog, two kids on a beach, a kitchen with a party in it. Under each one, the last time somebody called.'],'y':186,'grab':V(24,24)}),('case_board',838,{'y':156}),
 ('lamp',320,{'n':1,'c':WARM,'e':.8}),('lamp',700,{'n':2,'c':WARM,'e':.7}),('switch',180,{'lamps':[1,2]})],210,ground='565e62',gloom=.03)
room('guests_20','NYPD guest room',20,1240,'hall_20_north','727569',[
 ('plaster',40,1200,'727569'),back('FromGuests'),('bin',1140),('note',190,{'y':190,'title':'For everybody we bring in','text':'You are safe up here.\nEat when we eat.\nDo not open the front door,\nno matter whose voice it is.\nIf the lights go out, stay\nin your bunk.\n\nLt. N. Kowalski'}),
 *[('bed',250+176*i,{'k':'steel_bunk'}) for i in range(5)],('lamp',330,{'n':1,'c':WARM,'e':.8}),('lamp',700,{'n':2,'c':WARM,'e':.75}),('lamp',1060,{'n':3,'c':WARM,'e':.7}),('switch',216,{'lamps':[1,2,3]})],211,ground='565e62',gloom=.03)
room('wash_20','NYPD washroom',20,940,'hall_20_north','8a9698',[
 ('bath',40,900,'5d7284'),back('FromWash'),('wash',192),('wash',272),('toilet_stalls',368,{'foot':300}),('use_toilet',392),('use_toilet',459),
 ('look',540,{'verb':'Look at the wall','lines':['A list of names and minutes. Nobody gets more than three.'],'y':196,'grab':V(24,24)}),('paper_list',528,{'y':176}),
 *[('police_shower',574+86*i,{'foot':300}) for i in range(3)],('towel_hooks',846,{'y':176}),
 ('lamp',270,{'n':1,'c':COLD,'e':.75}),('lamp',690,{'n':2,'c':COLD,'e':.75}),('switch',180,{'lamps':[1,2]})],212,ground='4f575b',gloom=.03)
cell=lambda n:dict(name=f'Cell{n}',script='cell_door',y=0,groups=['cell_doors'],number=n)
room('cells_20','NYPD holding cells',20,1500,'hall_20_north','626b70',[
 ('concrete',0,'656d72'),
 ('text',74,('1',166,'b8c0c4',4)),('cell_toilet',58,{'foot':300}),('cell_bench',128,{'foot':300}),('stash',208,{'name':'Mat1','what':'mat','y':266,'holds':I('lockpick'),'reach':30.0,'grab':V(70,16)}),('tallies',250,{'y':186}),('look',280,{'verb':'Look at the scratches','lines':['Somebody counted. Not days, there are too many for that.'],'y':198,'grab':V(34,18)}),('lamp',215,{'n':1,'c':COLD,'e':.7}),('thing',390,cell(1)),
 ('thing',750,camera('Police cells')),('height_chart',450,{'y':150}),('look',482,{'verb':'Look at the chart','lines':['Five feet, six feet. One mark is above the top line, with a question mark.'],'y':210,'grab':V(30,56)}),('tray_table',540,{'foot':302}),('look',598,{'verb':'Look at the table','lines':['Ink, cards, a box of gloves. They still take fingerprints. Habit, I guess.'],'y':254,'grab':V(52,24)}),
 ('leaf',720,{'name':'ToBase','where':'Back to the office','to':'checkpoint_20','at':'FromCells','spot':'FromBase','look':'block_door'}),('note',818,{'y':188,'title':'Holding','text':'No ID, no entry.\nThey stay until I say so.\nWater every four hours.\nTalk to them.\nIf one of them does not\nblink, get Delgado.\n\nN. K.'}),('pool_bench',838,{'foot':300}),('leaf',956,{'name':'ToHall','where':'Out to the hall','to':'hall_20_north','at':'FromCells','spot':'WayIn','look':'block_door'}),('text',972,('HALL',130,'b8c0c4',1)),('lamp',560,{'n':2,'c':COLD}),('lamp',900,{'n':3,'c':COLD}),
 ('thing',1098,cell(2)),('text',1416,('2',166,'b8c0c4',4)),('cell_bench',1196,{'foot':300}),('stash',1276,{'name':'Mat2','what':'mat','y':266,'holds':I('shiv'),'reach':30.0,'grab':V(70,16)}),('cell_toilet',1398,{'foot':300}),('lamp',1285,{'n':4,'c':COLD,'e':.7,'f':.4}),
 ('switch',690,{'lamps':[1,2,3,4]})],206,ground='4f575b',gloom=.03)
# The control room, behind the office: every camera of the floor on one wall. See Cctv.
_has=has; has=lambda n:n!='intercom' and _has(n) # nobody calls in there
room('cctv_20','NYPD control room',20,900,'hall_20_north','5b656d',[
 ('steel',40,860),('leaf',100,{'name':'ToBase','where':'Back to the office','to':'checkpoint_20','at':'FromCameras','spot':'FromBase','look':'block_door'}),
 ('server_rack',216,{'foot':300}),('server_rack',268,{'foot':300}),('gear_cases',326,{'foot':302}),('stash',356,{'name':'GearCase','what':'equipment case','y':268,'holds':I(*['tripod_camera']*3,*['motion_sensor']*3),'reach':24.0,'grab':V(28,32)}),('look',268,{'verb':'Look at the recorders','lines':['Every camera of floor 20 runs into these. They keep nothing. The disks are full since day three.'],'y':220,'grab':V(48,60)}),
 *watching(460,'cctv_20',dict(owner_name='NYPD control room')),('stash',416,{'what':'desk drawer','y':276,'holds':I('batteries','cigarettes'),'reach':26.0}),('office_chair',546,{'foot':312}),
 ('note',620,{'y':186,'title':'At the screens','text':'One of us sits here, always.\nCall out what you see and\nWHERE. Then keep looking at\nit until the others answer.\nIf a picture goes black, that\nis also something you saw.\n\nN. K.'}),
 ('tray_table',650,{'foot':300}),('look',708,{'verb':'Look at the trays','lines':['Belts, keys, a wedding ring. Every tray has a name on a strip of tape.','Two of the names are crossed out.'],'y':250,'grab':V(52,24)}),('evidence_boxes',772,{'foot':302}),('stash',814,{'name':'Boxes','what':'boxes','y':270,'holds':I('cloth','electric_scrap')}),
 ('lamp',190,{'n':1,'c':COLD,'e':.7}),('lamp',720,{'n':2,'c':COLD,'e':.6}),('switch',176,{'lamps':[1,2]})],208,ground='4f575b',gloom=.03)
# the bars in front of the cells, before whoever stands in there
f=G+'scenes/cells_20.tscn'; t=open(f).read(); t=t.replace('[gd_scene format=3]\n\n','[gd_scene format=3]\n\n[ext_resource type="Texture2D" path="res://art/cell_front.png" id="bars"]\n',1)
for n,x in((1,40),(2,1110)): t+=f'\n[node name="CellFront{n}" type="Sprite2D" parent="."]\nz_index = 2\nvisibility_layer = 1\ntexture = ExtResource("bars")\ncentered = false\nposition = Vector2({x}, 112)\n'
open(f,'w').write(t)

# their stairs are of steel, not of oak like those in the flats
for n in('stairs_in','stairs_down'):
    i=Image.open(G+f'art/{n}.png').convert('RGBA'); q=i.load()
    for x in range(i.width):
        for y in range(i.height):
            r,g,b,a=q[x,y]
            if a and r>g+8: v=(r*3+g*4+b)//8; q[x,y]=(v*9//10,v,v*11//10,a)
    i.save(O+n.replace('stairs','steel_stairs')+'.png')
for n in('checkpoint_20','checkpoint_20_up'):
    f=G+f'scenes/{n}.tscn'; t=open(f).read(); t=re.sub(r'art/stairs_(in|down)\.png',r'art/steel_stairs_\1.png',t); open(f,'w').write(t)

# the toilets stand in stalls
f=G+'scenes/wash_20.tscn'; t=open(f).read(); t=re.sub(r'(\[node name="UseToilet\d"[^\[]*?script = ExtResource\("\d+"\)\n)',r'\1has_door = true\n',t); open(f,'w').write(t)

# --- outlets, and the sides that inner doors swing to
NAMES_=['checkpoint_20','checkpoint_20_up','ready_20','morgue_20','barracks_20','guests_20','wash_20','cells_20','cctv_20']
LIST=lambda ns:'['+','.join(f"G+'scenes/{b}.tscn'" for b in ns)+']'
src=open(HERE+'doors.py').read().replace("glob.glob(G+'scenes/apt_*.tscn')",LIST(NAMES_)); exec(compile(src,'doors','exec'),{'__name__':'__main__','HERE':HERE})
src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and",'for f in '+LIST(NAMES_)+" if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
