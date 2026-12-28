import os,sys; HERE=globals().get('HERE') or os.path.dirname(os.path.abspath(sys.argv[0]))+'/'
# After the rooms are made: each inner door swings to the side where nothing stands, or slides when both are taken.
import re,glob,os,sys; 0
G=os.path.dirname(os.path.dirname(HERE[:-1]))+'/'; import importlib.util; src=open(HERE+'geometry.py').read().replace("C='/home/user/game-experiment/'",'C=G').split("if __name__")[0]; exec(src)
WIDE=58; n={-1:0,1:0,0:0}
for f in glob.glob(G+'scenes/apt_*.tscn'):
    N=list(nodes(f)); t=open(f).read(); boxes=[(x,x+size(p)[0]) for _,ty,x,y,p,s,b in N if p and ty=='Sprite2D' and '/wall_' not in p and x+y!=0 and y<285 and y+size(p)[1]>160 and not re.search(r'(rubbish|litter|lamp_)',p)]
    boxes+=[(x-8,x+8) for _,ty,x,y,p,s,b in N if s in('light_switch','note')]+[(x-58,x+58) for _,ty,x,y,p,s,b in N if s in('window_blinds','balcony_door','closet','room_door','locked_door','wedged_door')]
    for name,ty,x,y,p,s,b in N:
        if s not in('side_door','bunker_door'): continue
        free=lambda a,z: not any(q[0]<z-4 and q[1]>a+4 for q in boxes)
        d=-1 if free(x-WIDE,x) else 1 if free(x+12,x+12+WIDE) else 0; n[d]+=1
        nb=re.sub(r'\nside = -?\d','',b); nb=re.sub(r'(\nscript = [^\n]*)',lambda m:m[1]+f'\nside = {d}',nb,count=1) if d!=-1 else nb
        t=t.replace(b,nb,1)
    for name,ty,x,y,p,s,b in N: # a laptop stands on the surface that is really under it
        if s=='laptop':
            on=[py+TOPS[k] for _,t2,px,py,p2,_2,_3 in N if p2 for k in [os.path.basename(p2)[:-4]] if k in TOPS and px-2<=x-12 and x+12<=px+size(p2)[0]+2]
            assert on,(f,'laptop in the air at',x)
            t=t.replace(b,re.sub(r'position = Vector2\([^)]*\)',f'position = Vector2({x:g}, {min(on)-5:g})',b,count=1),1)
    open(f,'w').write(t)
print('doors left, right, sliding:',n)
