# What stands where in every generated room: furniture behind an open inner door, small things that are not on a surface.
import re,glob,os,sys
from PIL import Image
C='/home/user/game-experiment/'
TOPS={m[0]:float(m[1]) for m in re.findall(r'"(\w+)": ([\d.]+)',re.search(r'const TOPS := \{(.*?)\n\}',open(C+'scripts/hauling.gd').read(),re.S)[1])}
def nodes(f):
    t=open(f).read(); ext=dict(re.findall(r'\[ext_resource type="\w+" path="res://([^"]+)" id="(\w+)"\]',t)); ext={v:k for k,v in ext.items()}
    for b in re.split(r'\n(?=\[node )',t)[1:]:
        n=re.search(r'name="([^"]+)" type="(\w+)"',b); 
        if not n: continue
        p=re.search(r'\nposition = Vector2\(([-\d.]+), ([-\d.]+)\)',b); x,y=(float(p[1]),float(p[2])) if p else (0,0)
        tex=re.search(r'\ntexture = ExtResource\("(\w+)"\)',b); sc=re.search(r'\nscript = ExtResource\("(\w+)"\)',b)
        yield n[1],n[2],x,y,ext[tex[1]] if tex else '',os.path.basename(ext[sc[1]])[:-3] if sc else '',b
def size(p): return Image.open(C+p).size
if __name__=='__main__':
    for f in sorted(glob.glob(C+'scenes/apt_*.tscn')+glob.glob(C+'scenes/office_apartment.tscn')):
        N=list(nodes(f)); spr=[(n,x,y,*size(t),os.path.basename(t)[:-4]) for n,ty,x,y,t,s,b in N if t and ty=='Sprite2D' and '/wall_' not in t and x+y!=0]
        r=os.path.basename(f)[:-5]
        for n,ty,x,y,t,s,b in N:
            if s in('side_door','bunker_door'):
                hit=[(q[5],round(q[1]),round(q[1]+q[3])) for q in spr if q[1]<x-3 and q[1]+q[3]>x-57 and q[2]<285 and q[2]+q[4]>160]
                if hit: print(r,'door',x,'<-',hit)
            if s=='laptop':
                on=[(q[5],q[1],q[1]+q[3],q[2]+TOPS.get(q[5],-999)) for q in spr if q[1]-2<=x-17 and x+17<=q[1]+q[3]+2 and q[5] in TOPS]
                print(r,'laptop',x,y,'on',on or 'NOTHING', [q[5] for q in spr if q[1]<x<q[1]+q[3]])
