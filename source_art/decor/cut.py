# Takes the drawn sheets apart into art/<name>.png. Where PixelLab made something else of the blocks, the blocks themselves
# are used, in the colours of the palette.
#   python3 cut.py
import os,json,random
import numpy as np
from PIL import Image
from scipy import ndimage
import sheets
HERE=sheets.HERE; ART=HERE+'../../art/'; boxes=json.load(open(sheets.RAW+'boxes.json'))
# name: [left, up, right] so much more than the block, only the largest part or all
DRAWN={'door_off':[2,2,12,1],'valves':[4,2,4,1],'bag_scanner':[2,2,2,0],'queue_posts':[0,2,0,0],'evidence_boxes':[0,2,2,0],'clothesline':[0,2,4,0],'tool_cart':[4,0,6,1],'wall_gauges':[2,2,2,1],'folding_chairs':[0,0,0,0],'laundry_bags':[4,2,4,0],'water_pallet':[0,2,2,0],'blower':[0,4,2,0],'kids_drawings':[2,4,2,0],'water_queue':[0,6,2,0],'cones':[2,4,4,0],'drip_buckets':[3,7,5,0],'pump_hose':[2,4,4,0]}
def cut(name,l,u,r,only):
    n,x,y,w,h=boxes[name]; a=np.array(Image.open(sheets.RAW+f'drawn_{n}.png').convert('RGBA'))
    x0,y0,x1,y1=max(x-l,0),max(y-u,0),min(x+w+r,400),min(y+h+3,176); a=a[y0:y1,x0:x1].copy(); a[...,3]=np.where(a[...,3]>110,255,0)
    lab,k=ndimage.label(a[...,3]>0,np.ones((3,3))); size=ndimage.sum(a[...,3]>0,lab,range(1,k+1)); keep=[1+int(np.argmax(size))] if only else [i+1 for i,s in enumerate(size) if s>9]
    a[~np.isin(lab,keep)]=0; return Image.fromarray(a)
def save(name,im): im=im.crop(im.getbbox()); im.save(ART+name+'.png'); print(name,*im.size)
for name,q in DRAWN.items():
    im=cut(name,*q)
    save(name,im)
# the bear and the candles, with a jar of flowers from the blocks
n,x,y,w,h=boxes['door_shrine']; a=Image.open(sheets.RAW+f'drawn_{n}.png').convert('RGBA'); s=Image.new('RGBA',(92,46)); f=sheets.ALL['door_shrine'].im.crop((60,8,88,42)); s.paste(a.crop((x+28,y-3,x+100,y+44)).crop((0,0,68,47)),(0,0)); s.alpha_composite(f,(64,11)); save('door_shrine',s)
# blocks
def write(p,t,x,y,c):
    T={'N':'111101101101101','Y':'101101010010010','P':'111101111100100','D':'110101101101110'}
    for ch in t:
        for i,o in enumerate(T[ch]):
            if o=='1': p.b(x+i%3,y+i//3,x+i%3+1,y+i//3+1,c)
        x+=4
p=sheets.ALL['shield_rack']
for x in(8,37,66): p.b(x,14,x+1,96,'a7b2bc'); p.b(x+21,14,x+22,96,'5c6772'); p.b(x+4,23,x+9,37,'46606c'); p.b(x+4,68,x+18,69,'5c6772'); p.b(x+4,80,x+18,81,'5c6772'); write(p,'NYPD',x+4,56,'2a3f62')
p=sheets.ALL['coffee_table_urn']; p.b(4,49,88,52,'a9a698'); p.b(34,10,36,44,'5c6772'); p.b(30,61,31,84,'a9a698'); p.b(60,61,61,84,'a9a698'); p.b(20,24,26,30,'5c6772')
p=sheets.ALL['camp_stove']; p.b(2,34,70,35,'a57a58'); p.b(12,8,14,24,'c3ccd4'); p.b(37,8,40,24,'5c6772'); p.b(50,20,52,34,'5377ad')
p=sheets.ALL['switch_cabinet']; p.b(0,0,1,112,'8f9aa6'); p.b(63,0,64,112,'3a434e'); p.b(2,20,4,28,'1b1f26')
p=sheets.ALL['tray_table']; p.b(0,24,116,25,'5c6772')
for m in('shield_rack','coffee_table_urn','camp_stove','switch_cabinet','tray_table','rota_board','radio_charger','fallen_tiles','bags_pile'): save(m,sheets.ALL[m].im)
# mould grows in specks, thick in the middle; paper comes off the wall in long tongues
r=np.random.default_rng(5); W,H=124,96
def noise(cell): g=r.random((H//cell+3,W//cell+3)); return ndimage.zoom(g,cell,order=1)[:H,:W]
yy,xx=np.mgrid[0:H,0:W]; f=1-np.hypot((xx-62)/62.,(yy-6)/88.); v=.5*noise(14)+.3*noise(6)+.2*r.random((H,W))+.75*f
a=np.zeros((H,W,4),np.uint8)
for t,c in((.86,(92,102,86,120)),(.98,(66,76,64,190)),(1.1,(44,52,45,225)),(1.2,(32,38,34,240))): a[v>t]=c
save('mould',Image.fromarray(a))
W,H=72,112; a=np.zeros((H,W,4),np.uint8); a[...]=0
for i,(x0,w,h) in enumerate(((2,24,84),(24,22,108),(44,26,66))): # bare plaster behind, each strip with its end curled over
    for y in range(h):
        e=int(2*np.sin(y/9.+i)); l,q=x0+max(e,0),x0+w+e; a[y,l:q]=(134,128,116,255); a[y,l:l+1]=(98,93,84,255)
        if y%23==7+i*3: a[y,l+3:q-6]=(112,106,96,255)
    for y in range(h-20,h+3): 
        if y<H: k=int(5*np.sin((y-h+20)/7.)); a[y,x0+2+k:x0+w-1+k]=(196,188,170,255) if y<h-1 else (150,143,128,255); a[y,x0+2+k]=(224,217,200,255)
save('peeled_wall',Image.fromarray(a))
