import os,sys; HERE=globals().get('HERE') or os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
# After doors.py: outlets low on the walls, near everything with a cord and at least one in every room; heaters and coolers.
import re,glob,os,sys; 0
G=os.path.dirname(os.path.dirname(HERE[:-1]))+'/'; src=open(HERE+'geometry.py').read().replace("C='/home/user/game-experiment/'",'C=G').split("if __name__")[0]; exec(src)
CORDS=re.findall(r'"(\w+)"',re.search(r'const CORDS := \[(.*?)\]',open(G+'scripts/outlet.gd').read())[1]); CORD=90; Y=275
for_all={}; PUT={'apt_2401':'heater','apt_2506':'heater','apt_2508':'heater','storage_24':'heater','apt_2403':'portable_ac','apt_2601':'portable_ac','apt_2602':'portable_ac','apt_2603':'portable_ac'}
WIDE={'closet':56,'balcony_door':62,'room_door':36,'locked_door':36,'wedged_door':36,'escape_window':50,'lift':60}
def edit(f):
    r=os.path.basename(f)[:-5]; t=open(f).read(); t=re.sub(r'\n\[node name="(Outlet|Warmer)\d+".*?(?=\n\[node |\Z)','',t,flags=re.S); open(f,'w').write(t); N=list(nodes(f)); w=max(float(q) for q in re.findall(r'\nwidth = ([\d.]+)',t))
    walls=sorted(x for n,ty,x,y,p,s,b in N if s in('side_door','bunker_door')); hall='hall' in r
    low=[(x,x+size(p)[0]) for n,ty,x,y,p,s,b in N if p and ty=='Sprite2D' and not re.search(r'litter|rubbish|glass|papers|rubble|shoe\.',p) and not re.search(r'wall_apt|wall_hall|wall_st|wall_ma|_wall\.|wallpaper',p) and x+y!=0 and y<285 and y+size(p)[1]>266]+[(x-WIDE[s],x+WIDE[s]) for n,ty,x,y,p,s,b in N if s in WIDE]+[(x-12,x+14) for x in walls]
    if not hall: low+=[(0,46),(w-46,w)]
    free=lambda a,b: not any(p<b and q>a for p,q in low)
    rooms=list(zip([40]+[x+14 for x in walls],[x-14 for x in walls]+[w-40])); have=[]
    def outlet(a,b,near,reach):
        near=min(max(near,a+8),b-8); best=None
        for d in range(0,int(reach),4):
            for x in (near-d,near+d):
                if a+6<x<b-6 and free(x-6,x+6): return round(x)
        return round(near)
    new=''
    gaps=[]
    for a,b in rooms:
        x=int(a)+4
        while x<b-40:
            y=x
            while y<b-4 and free(x,y+2): y+=2
            if y-x>=38: gaps.append((x,y-x))
            x=max(y,x)+2
    pass
    if r in PUT: # where the floor is free, in the largest room
        k=PUT[r]; W,H=size('art/%s.png'%k); spot=None
        for a,b in sorted(rooms,key=lambda q:q[0]-q[1]):
            for x in range(int(a)+4,int(b)-W-3,2):
                if free(x-1,x+W+2): spot=x; break
            if spot: break
        if spot: new+=f'\n[node name="Warmer1" type="Sprite2D" parent="."]\nvisibility_layer = 1\ntexture = ExtResource("{k}")\ncentered = false\nposition = Vector2({spot}, {301-H})\n'; low.append((spot,spot+W)); N.append(('Warmer1','Sprite2D',spot,301-H,f'art/{k}.png','',''))
        print(r,k,spot)
    for a,b in rooms:
        if b-a<70: continue
        need=[x+size(p)[0]/2 for n,ty,x,y,p,s,b2 in N if p and os.path.basename(p)[:-4] in CORDS and a-14<=x+size(p)[0]/2<=b+14]
        for c in need:
            if not any(abs(o-c)<CORD-6 and a<o<b for o in have): have.append(outlet(a,b,c+20,70))
        step=420 if not hall else 620
        for c in ([ (a+b)/2 ] if b-a<step*1.4 else [a+(b-a)*(i+.5)/round((b-a)/step) for i in range(round((b-a)/step))]):
            if not any(abs(o-c)<step*.55 and a<o<b for o in have): have.append(outlet(a,b,c,step/2))
    out='\n'.join(f'\n[node name="Outlet{i+1}" type="Node2D" parent="."]\nposition = Vector2({x}, {Y})\nscript = ExtResource("outlet")' for i,x in enumerate(sorted(have)))+'\n'
    t=re.sub(r'\[ext_resource [^\n]*id="(outlet|heater|portable_ac)"\]\n','',t)
    ext='[ext_resource type="Script" path="res://scripts/outlet.gd" id="outlet"]\n'+(f'[ext_resource type="Texture2D" path="res://art/{PUT[r]}.png" id="{PUT[r]}"]\n' if 'Warmer1' in new else '')
    i=t.index('[ext_resource'); t=t[:i]+ext+t[i:]
    first=[m.start() for m in re.finditer(r'\n\[node ',t)]; wall=t.index('\n[node name="Wall"') if '\n[node name="Wall"' in t else first[1]; j=next(k for k in first if k>wall) # right behind everything
    t=t[:j]+out+t[j:].rstrip('\n')+'\n'+new; open(f,'w').write(t); return len(have)
n=sum(edit(f) for f in sorted(glob.glob(G+'scenes/apt_*.tscn')+glob.glob(G+'scenes/hall_*.tscn')+[G+'scenes/%s.tscn'%x for x in('office_apartment','hallway','machine_room','storage_24')]) if 'duct' not in f and '\nwidth = ' in open(f).read())
print('outlets:',n)
