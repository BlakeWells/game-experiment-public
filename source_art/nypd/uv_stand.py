# The UV lights of the police: two violet tubes on a stand. Set up, on the floor in one piece, in the bag, and carried.
#   python3 source_art/nypd/uv_stand.py
# scripts/uv_lamp.gd draws the tubes over it while they burn, at TUBES.
import os,sys
from PIL import Image,ImageDraw
ART=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[0]))))+'/art/'
DARK,STEEL,MID,LIGHT,PALE,TUBE,YELLOW='#1f252b','#3b444d','#59636d','#7f8a94','#a9b2b8','#3a3158','#b08a34'
def new(w,h): i=Image.new('RGBA',(w,h)); d=ImageDraw.Draw(i); return i,lambda x,y,x2,y2,c:d.rectangle([x,y,x2-1,y2-1],fill=c),d
def head(b,x,y): # 44 wide, 22 high: a tin box with two tubes behind a cage of wire, and a yellow plate
    b(x,y,x+44,y+22,STEEL); b(x,y,x+44,y+1,LIGHT); b(x,y+21,x+44,y+22,DARK); b(x+3,y+3,x+41,y+19,DARK)
    for t in(5,12): b(x+4,y+t,x+40,y+t+4,TUBE); b(x+3,y+t,x+5,y+t+4,PALE); b(x+39,y+t,x+41,y+t+4,PALE)
    for k in(12,22,32): b(x+k,y+3,x+k+1,y+19,MID)
    b(x,y+4,x+2,y+18,MID); b(x+42,y+4,x+44,y+18,MID)
# up: 108 high, the head at eye level
i,b,d=new(52,108); head(b,4,0)
b(17,22,35,24,MID); b(24,24,28,30,DARK); b(25,28,27,88,MID); b(25,28,26,88,LIGHT); b(23,48,29,51,DARK); b(23,52,24,54,PALE)
for x,c in((6,STEEL),(46,STEEL),(26,MID)): d.line([26,70,x,105],fill=c,width=2)
b(16,86,37,87,DARK); [b(x-2,105,x+3,108,DARK) for x in(6,26,46)]
b(29,78,40,90,YELLOW); b(29,78,40,79,'#d1ab55'); b(31,82,38,86,DARK) # the box where the cable goes in
d.line([(40,88),(44,96),(43,104),(51,107)],fill=DARK,width=1)
i.save(ART+'gadgets/uv_stand.png')
# in one piece on the floor
i,b,d=new(76,24); head(b,0,2)
for y,c in((8,MID),(12,STEEL),(16,DARK)): b(44,y,74,y+2,c); b(74,y,76,y+2,DARK)
b(54,6,57,20,DARK); b(66,6,68,20,DARK)
i.save(ART+'clothes/floor_uv_stand.png')
# in a bag
i,b,d=new(24,54); b(4,0,20,34,STEEL); b(4,0,20,1,LIGHT); b(6,3,18,32,DARK); b(7,4,11,31,TUBE); b(13,4,17,31,TUBE); [b(6,y,18,y+1,MID) for y in(12,22)]
for x,c in((7,MID),(11,STEEL),(15,MID)): b(x,34,x+2,52,c); b(x,52,x+2,54,DARK)
b(5,40,19,42,DARK); i.save(ART+'clothes/icon_uv_stand.png')
