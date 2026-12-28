# Thirty decorations for floors 20 to 23 and the checkpoint. Each is drawn here as flat blocks at true scale; PixelLab then
# gives the blocks their material (one picture for each sheet), and cut.py takes them apart.
#   python3 sheets.py            writes raw/blocks_<n>.png and raw/boxes.json
#   python3 sheets.py draw 0 3   also asks PixelLab for those sheets
import os,sys,io,json,base64,urllib.request
from PIL import Image,ImageDraw
HERE=os.path.dirname(os.path.abspath(__file__))+'/'; RAW=HERE+'raw/'; os.makedirs(RAW,exist_ok=True)
W,H=400,176
D='1b1f26'; ST='8f9aa6'; S2='77828e'; S3='565f6a'; S4='3a434e'; WH='d6d3c6'; BR='b98a5e'; WD='8a6146'; W2='6d4a36'; OR='c08a3e'; RD='a04a3a'; BL='35568a'; B2='263b5c'; TE='4f7f86'; GR='5d6a4e'; YE='d0a848'
class P:
    def __init__(s,name,w,h): s.name,s.w,s.h=name,w,h; s.im=Image.new('RGBA',(w,h)); s.d=ImageDraw.Draw(s.im)
    def b(s,x0,y0,x1,y1,c): s.d.rectangle([x0,y0,x1-1,y1-1],fill='#'+c)
    def o(s,x0,y0,x1,y1,c): s.d.ellipse([x0,y0,x1-1,y1-1],fill='#'+c)
    def l(s,p,c,w=1): s.d.line(p,fill='#'+c,width=w)
    def poly(s,p,c): s.d.polygon(p,fill='#'+c)
ALL={}
def piece(w,h):
    def f(fn): p=P(fn.__name__,w,h); fn(p); ALL[fn.__name__]=p; return fn
    return f
# --- the checkpoint and floor 20
@piece(112,54)
def queue_posts(p):
    for x in(6,54,102): p.b(x,2,x+4,50,S2); p.b(x-1,0,x+5,8,S4); p.b(x-6,50,x+10,54,S4)
    p.b(10,10,54,15,BL); p.b(58,10,102,15,BL)
@piece(136,88)
def bag_scanner(p):
    p.b(0,54,136,60,S4); p.b(0,52,136,55,D); p.b(34,6,102,54,ST); p.b(34,6,102,10,WH); p.b(34,20,40,54,D); p.b(96,20,102,54,D); p.b(46,18,90,46,S2); p.b(60,0,80,6,S4)
    for x in(8,34,98,124): p.b(x,60,x+5,86,S3)
    p.b(4,86,132,88,D); p.b(8,38,28,52,WD); p.b(14,34,22,38,W2); p.b(40,64,96,80,S3)
@piece(96,108)
def shield_rack(p):
    p.b(0,4,4,108,S4); p.b(92,4,96,108,S4); p.b(0,4,96,8,S4); p.b(0,98,96,103,S4)
    for x in(8,37,66): p.b(x,14,x+22,96,S2); p.b(x,14,x+22,16,ST); p.b(x+3,22,x+19,38,'31444c'); p.b(x+3,54,x+19,62,D); p.b(x+3,55,x+19,61,WH)
@piece(84,66)
def evidence_boxes(p):
    for x,y,w,h in((0,36,40,30),(43,38,41,28),(14,8,44,28)): p.b(x,y,x+w,y+h,'a59a80'); p.b(x,y,x+w,y+6,'8a7a55'); p.b(x+12,y+10,x+w-12,y+18,WH); p.b(x,y+21,x+w,y+24,RD)
@piece(74,34)
def cones(p):
    for x in(4,46):
        for i in range(28): w=2+i*10//28; p.b(x+12-w,2+i,x+12+w,3+i,'c4693a' if not 10<i<18 else WH)
        p.b(x-3,30,x+27,34,S4)
    p.b(18,8,58,11,YE)
@piece(104,60)
def water_pallet(p):
    p.b(0,52,104,56,WD); 
    for x in(2,48,94): p.b(x,56,x+8,60,W2)
    for y in(2,18,35):
        for x in range(4,98,8): p.b(x,y+3,x+7,y+16,'8fb0ba'); p.b(x+2,y,x+5,y+3,BL); p.b(x,y+8,x+7,y+12,TE)
@piece(116,62)
def tray_table(p):
    p.b(0,20,116,25,S2)
    for x in(8,102): p.b(x,25,x+5,62,S3)
    p.b(8,48,107,51,S3)
    for x,c in((6,S3),(44,S3),(82,S3)): p.b(x,8,x+28,20,c); p.b(x-1,7,x+29,10,ST)
    p.b(12,3,20,8,D); p.b(50,1,60,8,BR); p.b(88,4,96,8,WH)
@piece(92,88)
def coffee_table_urn(p):
    p.b(0,44,92,49,WH); p.b(4,49,88,84,'c9c6b8'); p.b(4,60,88,61,'a9a698'); p.b(8,84,14,88,D); p.b(78,84,84,88,D)
    p.b(10,8,36,44,ST); p.b(14,2,32,8,S2); p.b(20,30,26,36,D); p.b(12,10,15,42,WH)
    for x in(44,54,64): p.b(x,30,x+8,44,WH); p.b(x,34,x+8,37,BR)
    p.b(76,36,86,44,RD)
@piece(130,64)
def folding_chairs(p):
    for x in(0,46,92): p.b(x+4,0,x+34,18,S3); p.b(x+4,0,x+34,3,S2); p.b(x+2,0,x+5,62,S4); p.b(x+33,0,x+36,62,S4); p.b(x,32,x+38,38,S3); p.b(x,32,x+38,34,S2); p.l([(x+4,38),(x+34,62)],S4,3); p.l([(x+34,38),(x+4,62)],S4,3)
@piece(76,38)
def radio_charger(p):
    p.b(0,28,76,38,S4); p.b(0,28,76,30,S3)
    for i,x in enumerate((6,24,42,60)):
        if i==2: p.b(x,26,x+10,28,D); continue
        p.b(x,10,x+10,30,D); p.b(x+2,0,x+4,10,D); p.b(x+2,14,x+8,18,TE); p.b(x+4,32,x+7,34,'7fd08a')
@piece(84,46)
def bags_pile(p):
    for x,y,w,h,c in((0,16,34,30,D),(48,14,36,32,D),(22,4,38,42,'262b33')): p.o(x,y,x+w,y+h+8,c); p.b(x+w//2-3,y-4,x+w//2+4,y+3,c); p.l([(x+8,y+10),(x+12,y+24)],S4,1)
    p.b(0,44,84,46,D)
# --- floor 21, where the water stood
@piece(120,96)
def mould(p):
    import random; r=random.Random(4)
    for i in range(70): x,y=int(r.gauss(60,24)),int(abs(r.gauss(0,34))); q=r.randint(3,13); p.o(x-q,y-q,x+q,y+q,r.choice(['3a4238','454c40','333a33','4c5446']))
@piece(64,104)
def peeled_wall(p):
    p.poly([(4,0),(58,0),(54,30),(60,60),(48,96),(20,100),(10,70),(14,40)],'9a978c'); p.poly([(4,0),(24,0),(16,26),(18,44),(8,30)],'b7b3a6'); p.poly([(20,100),(48,96),(44,80),(26,84)],'c4c0b2')
    for y in(20,44,66): p.b(18,y,50,y+1,'7b786e')
@piece(78,58)
def blower(p):
    p.b(6,4,66,52,'3f6a7c'); p.o(12,6,56,50,D); p.o(17,11,51,45,S4); p.o(29,23,39,33,ST); p.b(60,16,78,40,'2f5262'); p.b(6,52,66,58,D); p.b(26,0,46,4,S4)
    for a in((34,12,34,44),(18,28,50,28)): p.l([a[:2],a[2:]],S2,2)
@piece(104,48)
def pump_hose(p):
    p.b(0,18,40,44,RD); p.b(0,18,40,22,'c0604c'); p.b(8,8,32,18,S4); p.b(2,44,38,48,D); p.b(40,26,50,34,S2)
    for i in range(3): p.d.ellipse([50+i*5,8+i*6,102-i*5,46-i*3],outline='#4f5a44',width=4)
    p.b(48,28,58,33,'4f5a44')
@piece(96,34)
def drip_buckets(p):
    for x,w,c in((0,30,BL),(36,24,ST),(66,30,'b8b4a4')): h=26 if w>24 else 20; p.poly([(x,34-h),(x+w,34-h),(x+w-4,34),(x+4,34)],c); p.b(x-0,34-h,x+w,37-h,S4); p.b(x+3,36-h,x+w-3,38-h,'6f94a0')
@piece(70,150)
def door_off(p):
    p.poly([(14,2),(66,0),(56,150),(2,150)],'7d6a58'); p.poly([(20,12),(58,11),(53,66),(16,66)],'6b5948'); p.poly([(15,76),(52,76),(48,138),(10,138)],'6b5948'); p.b(48,76,53,82,ST); p.poly([(6,112),(58,112),(56,150),(2,150)],'5b4c3f')
@piece(112,22)
def fallen_tiles(p):
    for x,y,w,c in((0,12,40,'b9b6aa'),(30,6,38,'a5a296'),(66,12,46,'b9b6aa'),(52,2,24,'95928a')): p.poly([(x+4,y),(x+w,y+2),(x+w-3,y+9),(x,y+8)],c)
    for x in(8,48,60,100): p.b(x,18,x+6,22,'8a877c')
# --- floor 22, families
@piece(120,44)
def water_queue(p):
    for x,w,h,c in((0,24,38,BL),(28,24,38,WH),(56,18,30,TE),(78,24,38,BL),(106,14,24,OR)): p.b(x,44-h,x+w,44,c); p.b(x+3,40-h,x+w-8,44-h,c); p.b(x+w-7,40-h,x+w-2,44-h,D); p.b(x+4,52-h,x+w-4,54-h,D)
@piece(168,66)
def clothesline(p):
    p.l([(0,2),(84,8),(168,2)],WH,1)
    for x,w,h,c in((8,22,34,WH),(34,16,26,OR),(54,26,44,TE),(84,12,20,WH),(100,12,20,WH),(118,28,50,'8a5a58'),(150,12,28,S4)): p.b(x,6,x+w,6+h,c); p.b(x+2,3,x+4,9,BR); p.b(x+w-4,3,x+w-2,9,BR)
@piece(96,56)
def kids_drawings(p):
    for x,y,w,h,c in((0,4,28,22,RD),(32,0,28,22,BL),(66,6,28,22,YE),(10,32,28,22,TE),(46,30,24,24,D)): p.b(x,y,x+w,y+h,WH); p.b(x+5,y+12,x+w-5,y+14,c); p.o(x+w-11,y+3,x+w-4,y+10,c); p.b(x+7,y+6,x+9,y+18,c); p.b(x+12,y+8,x+14,y+18,c)
@piece(100,66)
def rota_board(p):
    p.b(0,0,100,62,ST); p.b(3,3,97,59,WH)
    for y in(14,25,36,47): p.b(6,y,94,y+1,S2)
    for x in(28,46,64,82): p.b(x,6,x+1,56,S2)
    for x,y,c in((32,17,RD),(50,17,BL),(68,28,RD),(32,39,BL),(86,39,RD),(50,50,D)): p.b(x,y,x+10,y+5,c)
    for y in(17,28,39,50): p.b(8,y+1,24,y+4,D)
    p.b(30,62,70,66,S3)
@piece(72,66)
def camp_stove(p):
    p.b(2,34,70,64,WD); [p.b(2,y,70,y+1,W2) for y in(43,53)]; p.b(8,64,16,66,W2); p.b(56,64,64,66,W2)
    p.b(8,26,44,34,S4); p.b(10,24,42,26,D); p.b(12,8,40,24,ST); p.b(8,12,12,15,D); p.b(40,12,44,15,D); p.b(20,4,32,8,S2); p.b(50,20,62,34,BL); p.b(53,16,59,20,S2)
@piece(92,44)
def door_shrine(p):
    p.b(4,20,14,42,WH); p.b(18,28,26,42,RD); p.b(7,16,10,20,YE); p.b(21,24,23,28,YE)
    p.o(34,18,56,42,'8a6146'); p.o(36,6,54,22,'8a6146'); p.o(34,4,41,11,W2); p.o(49,4,56,11,W2); p.b(42,13,44,15,D); p.b(47,13,49,15,D)
    for x,c in((64,WH),(70,RD),(77,YE),(83,WH)): p.l([(x,16),(74,42)],GR,1); p.o(x-4,8,x+4,16,c)
    p.b(68,34,82,44,TE); p.b(0,42,92,44,D)
# --- floor 23, behind the walls
@piece(100,86)
def tool_cart(p):
    p.b(4,20,96,26,RD); p.b(4,46,96,51,RD); p.b(4,72,96,77,RD); p.b(4,20,8,77,'7a372c'); p.b(92,20,96,77,'7a372c'); p.o(8,76,18,86,D); p.o(82,76,92,86,D)
    p.b(14,10,38,20,S3); p.b(44,14,66,20,OR); p.b(72,4,78,20,ST); p.b(70,2,84,6,ST); p.b(14,34,44,46,YE); p.b(52,36,84,46,S3); p.b(16,58,60,72,BL); p.b(66,62,88,72,D)
@piece(84,78)
def wall_gauges(p):
    p.b(0,60,84,66,S2); p.b(0,70,84,75,'8a6650')
    for x in(4,32,60): p.b(x+8,24,x+12,60,S2); p.o(x-2,2,x+22,26,S4); p.o(x,4,x+20,24,WH); p.l([(x+10,14),(x+15,8)],RD,2); p.b(x+4,40,x+16,46,S3)
@piece(80,120)
def valves(p):
    for x,c in((12,S2),(34,'8a6650'),(58,S2)): p.b(x,0,x+8,120,c); p.b(x+1,0,x+3,120,WH if c==S2 else BR); p.b(x-2,20,x+10,25,S4); p.b(x-2,96,x+10,101,S4)
    for x,y,c in((16,48,RD),(38,70,BL),(62,42,RD)): p.d.ellipse([x-13,y-13,x+13,y+13],outline='#'+c,width=4); p.l([(x-11,y),(x+11,y)],c,2); p.l([(x,y-11),(x,y+11)],c,2); p.o(x-3,y-3,x+4,y+4,D)
@piece(64,112)
def switch_cabinet(p):
    p.b(0,0,64,112,S3); p.b(0,0,64,3,S2); p.b(4,6,60,106,D)
    for y in(12,30,48): 
        for x in range(8,54,9): p.b(x,y,x+7,y+12,S4); p.b(x+2,y+3,x+5,y+7,WH if x%2 else RD)
    p.b(8,68,56,84,S4); p.l([(12,84),(20,104),(36,92),(50,106)],YE,2); p.l([(40,84),(28,100),(16,106)],RD,2); p.b(28,70,36,80,YE)
@piece(96,62)
def laundry_bags(p):
    for x,y,w,h,c in((0,18,46,44,WH),(52,22,44,40,'a8a698'),(26,2,42,36,TE)): p.o(x,y,x+w,y+h+10,c); p.b(x+w//2-5,y-2,x+w//2+6,y+6,c); p.b(x+w//2-5,y+4,x+w//2+6,y+6,D)
    p.b(0,60,96,62,'8f8c80')
WORDS=['airport security belt posts with blue tape','airport bag scanner with a conveyor belt','rack with three police riot shields','stacked cardboard evidence boxes with red tape','traffic cones','pallet of water bottles','table with grey plastic trays','table with a steel coffee urn and paper cups','row of folding chairs','charging dock with walkie talkies','pile of black rubbish bags','patch of black mould','peeling wallpaper','blue floor drying fan','red water pump with a hose','three buckets','broken wooden door leaning','fallen ceiling tiles','row of water canisters','washing line with clothes','children drawings on paper','whiteboard with a table','camping stove with a pot on a wooden crate','teddy bear with candles and flowers','red tool cart','pressure gauges on pipes','pipes with round valve wheels','open electrical cabinet with loose wires','laundry bags']
WORD=dict(zip(ALL,WORDS))
def pack():
    sheets=[]; boxes={}
    todo=sorted(ALL.values(),key=lambda p:-p.h)
    for p in todo:
        for n,s in enumerate(sheets):
            done=False
            for shelf in s: # [y, height, x]
                if p.h<=shelf[1] and shelf[2]+p.w+6<=W: boxes[p.name]=[n,shelf[2],shelf[0]+shelf[1]-p.h,p.w,p.h]; shelf[2]+=p.w+10; done=True; break
            if not done:
                y=s[-1][0]+s[-1][1]+8
                if y+p.h+4<=H: s.append([y,p.h,6]); boxes[p.name]=[n,6,y,p.w,p.h]; s[-1][2]+=p.w+10; done=True
            if done: break
        else: sheets.append([[6,p.h,6+p.w+10]]); boxes[p.name]=[len(sheets)-1,6,6,p.w,p.h]
    return len(sheets),boxes
def main():
    n,boxes=pack(); json.dump(boxes,open(RAW+'boxes.json','w'),indent=0); out=[Image.new('RGBA',(W,H)) for _ in range(n)]
    for name,(k,x,y,w,h) in boxes.items(): out[k].alpha_composite(ALL[name].im,(x,y))
    for k,i in enumerate(out): i.save(RAW+f'blocks_{k}.png')
    print(len(ALL),'pieces on',n,'sheets')
    if sys.argv[1:2]==['draw']:
        b64=lambda f:base64.b64encode(open(f,'rb').read()).decode()
        for k in map(int,sys.argv[2:]):
            words=', '.join(WORD[m] for m,b in sorted(boxes.items(),key=lambda q:(q[1][2],q[1][1])) if b[0]==k)
            body=dict(description=words+', clean minimalist, flat straight front view, plain smooth surfaces with very few colours, present day apartment building, muted realistic colours, side-scrolling game props, no floor, no shadow, pixel art',image_size=dict(width=W,height=H),no_background=True,outline='lineless',shading='flat shading',detail='low detail',view='side',seed=11,init_image=dict(type='base64',base64=b64(RAW+f'blocks_{k}.png'),format='png'),init_image_strength=int(os.environ.get('STRENGTH','120')),color_image=dict(type='base64',base64=b64(os.environ['PALETTE']),format='png'))
            r=urllib.request.Request('https://api.pixellab.ai/v2/create-image-pixflux',json.dumps(body).encode(),{'Content-Type':'application/json','Authorization':'Bearer x'})
            a=json.load(urllib.request.urlopen(r,timeout=170)); d=a.get('data',a); open(RAW+f'drawn_{k}.png','wb').write(base64.b64decode(d['image']['base64'].split(',')[-1])); print('sheet',k,a.get('usage'))
if __name__=='__main__': main()
