# The main electrical room, floor 26: its pictures, its wall and its scene. Run by machine_rooms.py, which has everything it uses.
# Flat blocks seen from the front, like all furniture. No pictures were bought for it.
from PIL import ImageDraw
def block_picture(w,h):
    i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); return i,lambda x0,y0,x1,y1,c:d.rectangle([x0,y0,x1-1,y1-1],fill='#'+c),d
def cabinet(state): # 0 whole, 1 beaten, 2 torn open
    w,h=112,152; i,b,d=block_picture(w,h); rng=np.random.default_rng(26)
    b(0,0,w,h-6,'565f6a'); b(0,0,w,2,'7b8590'); b(0,2,2,h-6,'6b747e'); b(w-3,2,w,h-6,'3d434c'); b(4,h-6,w-4,h,'23272e')
    b(4,4,w-5,20,'2f343c'); b(6,6,w-7,18,'23272e') # the strip with its floors, written by the scene
    for k in range(3):
        x0=5+k*34; x1=x0+33
        if state==2 and k<2: # open: rails with breakers, half of them pulled out, and what hangs from them
            b(x0,23,x1,h-9,'101216'); b(x0,23,x1,24,'23272e')
            for r,y in enumerate((32,56,80)):
                b(x0+2,y+5,x1-2,y+7,'3d434c')
                for q in range(5):
                    if rng.random()<.45: continue
                    b(x0+3+q*6,y,x0+7+q*6,y+13,'8d9396'); b(x0+4+q*6,y+3,x0+6+q*6,y+7,'b0563f' if rng.random()<.5 else '23272e')
            for q in range(5):
                x=x0+4+q*6; y=94
                c=('c08a3e','b0563f','8d9396','2f343c')[q%4]
                for s_ in range(int(rng.integers(14,40))): x+=int(rng.integers(-1,2)); y+=1; b(max(x0+1,x),y,max(x0+1,x)+1,y+1,c)
            b(x0+6,h-13,x1-4,h-9,'23272e')
            continue
        b(x0,23,x1,h-9,'59636d'); b(x0,23,x1,24,'7b8590'); b(x1-1,24,x1,h-9,'3d434c'); b(x0,h-10,x1,h-9,'3d434c')
        b(x0+5,30,x0+15,40,'d6d5cf'); b(x0+6,31,x0+14,39,'bdbfbd'); d.line([x0+10,37,x0+(12 if k else 8),32],fill='#8a3a34') # dials
        b(x0+19,30,x0+28,40,'d6d5cf'); b(x0+20,31,x0+27,39,'bdbfbd'); d.line([x0+23,37,x0+25,32],fill='#23272e')
        for r in range(2):
            for q in range(4): b(x0+5+q*6,48+r*12,x0+9+q*6,56+r*12,'23272e'); b(x0+6+q*6,49+r*12,x0+8+q*6,52+r*12,'8d9396')
        b(x0+x1-x0-7,78,x1-4,90,'23272e'); b(x1-6,79,x1-5,84,'9ea4a8') # handle
        if k==1: # the sign that everybody knows
            for q in range(9): b(x0+15-q,98+q*2,x0+16+q,100+q*2,'d9b45a')
            b(x0+15,103,x0+17,109,'23272e'); b(x0+15,111,x0+17,113,'23272e')
        for y in range(120,136,4): b(x0+7,y,x1-8,y+1,'3d434c')
        if state==1 or state==2: # dents, and claws across the paint
            for q in range(4): d.line([x0+6+q*5,64+q*3,x0+14+q*5,104+q*4],fill='#2a2f36'); d.line([x0+7+q*5,64+q*3,x0+15+q*5,104+q*4],fill='#8d9396')
            b(x0+4,86,x0+13,94,'4a535c'); b(x0+4,86,x0+13,87,'3d434c')
    if state==2: # one door hangs from its lower hinge
        d.polygon([(2,52),(30,60),(24,146),(0,146)],fill='#4a535c'); d.line([(2,52),(30,60)],fill='#7b8590'); d.line([(30,60),(24,146)],fill='#3d434c')
        for q in range(4): d.line([6+q*4,70,10+q*4,112],fill='#2a2f36')
    return i
for k,n in enumerate(('main_cabinet','main_cabinet_beaten','main_cabinet_broken')): cabinet(k).save(O+n+'.png')
i,b,d=block_picture(76,52) # the board with a lamp for each floor; the game draws those and their numbers
b(0,0,76,52,'565f6a'); b(0,0,76,2,'7b8590'); b(73,2,76,52,'3d434c'); b(0,50,76,52,'3d434c'); b(4,5,72,47,'23272e'); b(5,6,71,46,'191c22')
i.save(O+'main_board.png')

W26=1900; TRAY='4e555f'
YELLOW=Raw('Color(1, 0.86, 0.55, 1)')
parts=[('concrete',0,'868b8b'),('front',80,{'at':'FromMachine','nail':False,'where':'Leave'}),
 ('note',206,{'y':190,'title':'On the wall','text':'MAIN ELECTRICAL ROOM\nAuthorized staff only.\n\nEvery floor hangs on what is in\nhere. Three cabinets:\n26 25  /  24 23 22  /  21 20\nOne fails, its floors go dark.'}),
 ('fuse_wall',250,{'y':150}),('cable_reel',262,{'foot':304}),
 ('thing',470,{'name':'Cabinet1','script':'main_cabinet','y':226,'number':0,'reach':46.0,'label_at':V(0,-92)}),
 ('valves',576,{'foot':292}),
 ('thing',760,{'name':'Cabinet2','script':'main_cabinet','y':226,'number':1,'reach':46.0,'label_at':V(0,-92)}),
 ('loose_cables',850,{'y':112}),
 ('thing',1050,{'name':'Cabinet3','script':'main_cabinet','y':226,'number':2,'reach':46.0,'label_at':V(0,-92)}),
 ('text',446,('26 25',159,'d9b45a',2)),('text',724,('24 23 22',159,'d9b45a',2)),('text',1026,('21 20',159,'d9b45a',2)),
 ('parts_shelf',1140,{'foot':302}),('stash',1188,{'what':'spare parts','y':250,'holds':I('electric_scrap','electric_scrap','work_gloves')}),
 ('thing',1330,{'name':'MainBoard','script':'main_board','y':180,'reach':34.0,'label_at':V(0,-42)}),
 ('note',1398,{'y':190,'title':'Beside the board','text':'Each floor has a lamp up here. It\nburns while the generator there runs.\n\nThe city sends nothing any more. No\ngenerator, no light. They all need\na spark plug to start.'}),
 ('generator',1500,{}),
 ('note',1580,{'y':190,'title':'On the wall','text':'GENERATOR, FLOOR 26\n1. Spark plug in.\n2. Pull the cord hard.\nThe elevator stops at 26\nonly while this runs.\n\nResidents: please stop\nborrowing the plug.'}),
 ('tool_cart',1626,{'foot':304}),('stash',1674,{'what':'tool cart','y':258,'holds':I('electric_scrap','cloth')}),
 ('lockers',1740),('stash',1778,{'what':'lockers','y':240,'holds':I('batteries')}),
 ('glow',470,{'y':140,'c':'Color(1, 0.72, 0.35, 1)','e':.5,'reach':44.0}),('glow',760,{'y':140,'c':'Color(1, 0.72, 0.35, 1)','e':.5,'reach':44.0}),('glow',1050,{'y':140,'c':'Color(1, 0.72, 0.35, 1)','e':.5,'reach':44.0}),
 ('glow',109,{'y':134,'c':'Color(1, 0.3, 0.2, 1)','e':.45,'reach':40.0,'power':False}), # the emergency lamp over the way out, on a battery
 ('lamp',330,{'n':1,'c':GREY,'on':True,'f':.5}),('lamp',905,{'n':2,'c':GREY,'on':True,'f':.0}),('lamp',1430,{'n':3,'c':GREY,'on':True,'f':.2}),('switch',160,{'lamps':[1,2,3]})]
room('machine_26','Main electrical room',26,W26,'hall_26_west','868b8b',parts,261,ground='6d7274',gloom=.015,power=False)
a=np.array(Image.open(O+'wall_machine_26.png')); hexed=lambda c:tuple(int(c[k:k+2],16) for k in(0,2,4))
def box(x0,y0,x1,y1,c): a[y0:y1,x0:x1,:3]=hexed(c)
for y,c in((118,TRAY),(130,'59636d')): # two trays with cables along the whole hallway, and what comes down from them into the cabinets
    box(150,y,1860,y+7,'2a2d31'); box(150,y,1860,y+1,c); box(150,y+6,1860,y+7,c)
    for k,cable in enumerate(('23272e','8a3a34','23272e','c08a3e')): box(150,y+1+k,1860,y+2+k,cable)
    for x in range(170,1860,60): box(x,y-3,x+3,y+9,TRAY)
for x in(470,760,1050):
    for k,cable in enumerate(('23272e','3d434c','8a3a34','23272e','3d434c','c08a3e')): box(x-24+k*8,124,x-20+k*8,152,cable); box(x-24+k*8,124,x-23+k*8,152,'59636d')
for x in(1330,): box(x-10,137,x-6,156,'23272e'); box(x+6,137,x+10,156,'8a3a34')
box(1480,137,1486,250,'23272e'); box(1480,137,1481,250,'59636d')
for x in(400,692,980): # keep clear: yellow and black before each cabinet, on the floor
    for q in range(0,140,10): box(x+q,293,x+q+5,296,'b99a4e')
Image.fromarray(a).save(O+'wall_machine_26.png')
