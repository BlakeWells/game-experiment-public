# Puts decorations into the halls of floor 23, whose generator is older: each as a picture right behind the outlets.
#   python3 floor_23.py          can be run again: what it put there before is replaced
import os,re
from PIL import Image
G=os.path.dirname(os.path.abspath(__file__))+'/../../'
PUT={'north':[('wall_gauges',146,160,None),('switch_cabinet',1236,None,298)],'east':[('laundry_bags',588,None,304),('tool_cart',138,None,304)],'west':[('valves',150,None,292),('wall_gauges',1330,160,None)]}
for side,all_ in PUT.items():
    f=G+f'scenes/hall_23_{side}.tscn'; t=open(f).read()
    t=re.sub(r'\[ext_resource type="Texture2D" path="res://art/\w+\.png" id="decor\d+"\]\n','',t); t=re.sub(r'\[node name="Decor\d+".*?(?=\n\[node|\Z)\n','',t,flags=re.S)
    res=''; nodes=''
    for i,(art,x,y,foot) in enumerate(all_,1):
        h=Image.open(G+f'art/{art}.png').height; y=y if y is not None else foot-h
        res+=f'[ext_resource type="Texture2D" path="res://art/{art}.png" id="decor{i}"]\n'
        nodes+=f'[node name="Decor{i}" type="Sprite2D" parent="."]\nvisibility_layer = 3\nposition = Vector2({x}, {y})\ntexture = ExtResource("decor{i}")\ncentered = false\n\n'
    k=t.index('[ext_resource'); t=t[:k]+res+t[k:]
    k=t.index('[node name="Outlet1"'); t=t[:k]+nodes+t[k:]
    open(f,'w').write(t); print(side,len(all_))
