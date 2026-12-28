# The security room of floor 26, its door in the hall, and the cameras that floors 25, 26 and 20 still lacked.
#   python3 source_art/cctv/cctv.py        can be run again: the room is written anew, its door and the cameras only once
# Run it after ../floors_20_22/floors_20_22.py and ../machine_rooms/machine_rooms.py, which write some of these places. The
# control room of the police is made by ../nypd/nypd.py. The tables in building.gd and Cctv are written by hand and have to fit.
import os,sys,re
TO=os.path.dirname(os.path.abspath(sys.argv[0]))+'/'; HERE=os.path.normpath(TO+'../floors_20_22')+'/'
exec(open(HERE+'rooms.py').read()); exec(open(TO+'watching.py').read())
I=lambda *a:list(a); GREY=Raw('Color(0.86, 0.97, 1, 1)')
_has=has; has=lambda n:n!='intercom' and _has(n)
room('security_26','Security room',26,900,'hall_26_north','5d656c',[
 ('concrete',0,'666e74'),('lockers',70),('stash',108,{'what':'locker','y':240,'holds':I('hand_torch','bandage'),'reach':28.0,'grab':V(34,52)}),('key_cabinet',164,{'y':166}),('look',182,{'verb':'Look at the keys','lines':['One hook for every flat on 25 and 26. All of them are empty.'],'y':184,'grab':V(18,18)}),
 ('server_rack',228,{'foot':300}),*watching(400,'cctv_26',dict(owner_name='Building security')),('stash',356,{'what':'desk drawer','y':276,'holds':I('batteries','cigarettes'),'reach':26.0}),('office_chair',484,{'foot':312}),
 ('note',548,{'y':184,'title':'Night log','text':'23:10 26 west, light out\\n23:40 26 north, nobody\\n00:05 26 north, a man at the\\nend of the hall. Stands.\\n01:30 still stands there\\n01:31 he is looking at me\\n01:32 26 north, nobody'}),
 ('radio_charger',580,{'y':176}),('note',668,{'y':190,'title':'To the management','text':'Somebody in the building is\\nlogged in to our cameras.\\nSame app, same pictures.\\nIt comes from floor 23.\\nI changed the password twice.\\nHe sent me the new one.'}),
 ('field_bed',574,{'foot':304}),('stash',640,{'name':'Bed','what':'field bed','y':286,'holds':I('book'),'reach':28.0}),
 ('front',760,{'at':'FromSecurity','nail':False}),('lamp',180,{'n':1,'c':GREY,'e':.7}),('lamp',650,{'n':2,'c':GREY,'e':.7,'f':.3}),('switch',738,{'lamps':[1,2]})],267,ground='4f575b',gloom=.03)

def without(t,names): return re.sub(r'\[node name="(?:%s)" .*?(?=\n\[node|\Z)'%'|'.join(names)+r'\n?','',t,flags=re.S)
def node(name,typ,**p): return f'[node name="{name}" type="{typ}" parent="."]\n'+''.join(f'{a} = {val(b)}\n' for a,b in p.items())+'\n'
def resources(t,ids):
    t=re.sub(r'\[ext_resource [^\n]*id="cctv\d"\]\n','',t); k=t.index('[ext_resource')
    return t[:k]+''.join(f'[ext_resource type="{a}" path="res://{b}" id="cctv{i}"]\n' for i,(a,b) in enumerate(ids.values()))+t[k:],{k_:f'ExtResource("cctv{i}")' for i,k_ in enumerate(ids)}

# --- its door, between the junction box and the elevator. It takes a staff card, and it has a keyhole.
X=640; f=G+'scenes/hall_26_north.tscn'; t=open(f).read()
t=without(t,['DoorSecurity\\w*','ToSecurity','FromSecurity'])
t,use=resources(t,{'door':('Texture2D','art/door.png'),'pixel_text':('Script','scripts/pixel_text.gd'),'pixel_light':('Script','scripts/pixel_light.gd'),'card_door':('Script','scripts/card_door.gd')})
t=t.replace('position = Vector2(650, 214)','position = Vector2(512, 214)').replace('position = Vector2(690, 214)','position = Vector2(870, 220)') # the switch, and the panel of the elevator
new=node('DoorSecurity','Sprite2D',visibility_layer=1,texture=use['door'],centered=False,position=V(X,143))
new+=node('DoorSecuritySign','Node2D',visibility_layer=1,position=V(X+29-31//2,132),script=use['pixel_text'],text=Q('SECURITY'),color=C('d9b45a'),pixel_size=1)
new+=node('DoorSecurityGap','Node2D',position=V(X+29,291),script=use['pixel_light'],kind=2,color=Raw('Color(0.55, 0.78, 0.8, 1)'),energy=0.9,width=56.0)
new+=node('ToSecurity','Node2D',visibility_layer=1,position=V(X+29,200),script=use['card_door'],card=Q('staff_card'),pins=5,leaf=N('DoorSecurity'),where=Q('Security room'),locked_line=Q('Locked. A card reader, and a keyhole for the day it fails.'),leads_to=path('security_26'),arrive_at=Q('WayIn'),label_at=V(0,-48))
new+=node('FromSecurity','Marker2D',position=V(X+29,316))
k=t.index('[node name="LightSwitch"'); open(f,'w').write(t[:k]+new+t[k:])
p=G+'art/wall_hall_26_north.png'; a=np.array(Image.open(p).convert('RGBA')); w=Wall.__new__(Wall); w.R=a[...,:3].copy(); w.door(X); a[...,:3]=w.R; Image.fromarray(a).save(p)

# --- the cameras
for place,x,name in(('hall_25_east',600,'25 east'),('hall_25_south',600,'25 south'),('machine_26',950,'26 electrical'),('stairs_20',560,'20 stairs')):
    f=G+f'scenes/{place}.tscn'; t=without(open(f).read(),['CameraCctv']); t,use=resources(t,{'wall_camera':('Script','scripts/wall_camera.gd')})
    open(f,'w').write(t.rstrip('\n')+'\n\n'+node('CameraCctv','Node2D',visibility_layer=1,position=V(x,112),script=use['wall_camera'],camera_name=Q(name),label_at=V(0,-10)).rstrip('\n')+'\n')
f=G+'scenes/hall_20_north.tscn'; t=open(f).read() # two hang there, and whoever calls out has to say which
for n in(1,2): t=re.sub(r'(\[node name="Camera%d" (?:(?!\n\[node).)*?camera_name = )"[^"]*"'%n,r'\1"20 north, %s"'%('left','right')[n-1],t,flags=re.S)
open(f,'w').write(t)
src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and","for f in [G+'scenes/security_26.tscn'] if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
