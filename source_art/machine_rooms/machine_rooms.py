# One machine room with a generator on every floor but 24, which had one, and the doors to them in the halls.
#   python3 machine_rooms.py        can be run again: rooms are written anew, doors only once
# Run it after ../floors_20_22/floors_20_22.py, which writes the halls of 21 and 20 without these doors, and the checkpoint
# with a generator of its own. The door to machine_22 stands in the halls of floor 22, which that script makes.
# Where the generators stand is in Building.GENERATORS and has to fit.
import os,sys,re
TO=os.path.dirname(os.path.abspath(sys.argv[0]))+'/'; HERE=TO+'../floors_20_22/'; HERE=os.path.normpath(HERE)+'/'
exec(open(HERE+'rooms.py').read())
I=lambda *a:list(a); GREY=Raw('Color(0.86, 0.97, 1, 1)')
def note(floor,more): return f'GENERATOR, FLOOR {floor}\n1. Spark plug in.\n2. Pull the cord hard.\nThe elevator stops at {floor}\nonly while this runs.\n\n'+more
_has=has; has=lambda n:n!='intercom' and _has(n) # nobody lives in there
def machines(floor,hall_name,wall,ground,parts,seed,gloom=.02,first=()):
    room(f'machine_{floor}','Machine room',floor,900,hall_name,wall,[('concrete',0,wall),*first,('front',760,{'at':'FromMachine','nail':False}),*parts],seed,ground=ground,gloom=gloom,power=False)

# 26: not a machine room but a long service hallway, the main electrical room of the whole building. The city's cables come up
# into three cabinets, each of which carries some of the floors (MainPower.CABINETS); the switch that puts the building on the
# generator instead stands before the generator. Its cabinets and its switch draw themselves, their pictures are made here.
exec(open(TO+'main_electrical.py').read())
# 25: the caretaker slept here for the first nights, beside the only thing that was warm.
machines(25,'hall_25_east','737a7c','565e62',[('field_bed',64,{'foot':304}),('stash',130,{'what':'field bed','y':286,'holds':I('matches','photo'),'reach':30.0}),('pipes_wall',90,{'y':150}),('generator',300,{}),('note',384,{'y':190,'title':'On the wall','text':note(25,'Someone took the plug on day 3.\nI heard them say sorry to it.\nHalf the boxes in the halls\nstill have one.')}),
 ('boiler',410),('boiler',500,{'foot':302}),('tool_wall',606,{'y':150}),('crate_parts',620),('stash',656,{'what':'box of parts','y':268,'holds':I('scrap_metal','electric_scrap')}),('lamp',470,{'n':1,'on':True,'c':GREY,'f':.4}),('rubbish',150),('switch',742,{'lamps':[1]})],251)
# 23: maintenance used it as a store until nobody could find anything in it.
machines(23,'hall_23_east','6f777b','54595c',[('parts_shelf',60),('stash',108,{'what':'shelf','y':250,'holds':I('electric_scrap','slat')}),('cable_reel',170,{'foot':304}),('valves',236,{'foot':292}),('tool_cart',330,{'foot':304}),('stash',378,{'what':'tool cart','y':258,'holds':I('scrap_metal','batteries')}),
 ('generator',520,{}),('note',604,{'y':190,'title':'On the wall','text':note(23,'Something listens when it starts.\nStart it, then be elsewhere.')}),('fuse_wall',632,{'y':150}),('pipe_stack',628,{'foot':304}),('loose_cables',430,{'y':112}),('lamp',470,{'n':1,'on':True,'c':GREY,'f':.6}),('papers',300),('switch',744,{'lamps':[1]})],231)
# 22: the residents of the four big flats never knew that it was here.
machines(22,'hall_22_east','8d9090','6d7274',[('boiler',70),('boiler',160),('wall_gauges',262,{'y':150}),('generator',420,{}),('note',502,{'y':190,'title':'On the wall','text':note(22,'Test run every first Monday,\n11:00. Tell all four flats\nbefore. They complain.')}),
 ('switch_cabinet',530,{'foot':300}),('tool_shelf',620),('stash',660,{'what':'shelf','y':250,'holds':I('disinfectant','cloth')}),('lamp',330,{'n':1,'on':True,'c':GREY}),('lamp',640,{'n':2,'c':GREY}),('switch',738,{'lamps':[1,2]})],221)
# 21: the water stood in here as well. They pumped it out, and it never ran since.
machines(21,'hall_21_east','6a757b','4c5860',[('pump_hose',64,{'foot':304}),('blower',190,{'foot':304}),('mould',90,{'y':114}),('pipes_wall',270,{'y':150}),('file_cabinet',390),('stash',408,{'what':'cabinet','y':256,'holds':I('spark_plug','batteries')}),('generator',560,{}),
 ('note',470,{'y':190,'title':'On the wall','text':note(21,'Dried it, oiled it, new plug is\nin the cabinet. I am not the one\nwho pulls that cord. Not after\nwhat came up with the water.')}),('drip_buckets',634,{'foot':304}),('mould',620,{'y':116}),('lamp',440,{'n':1,'on':True,'c':GREY,'f':.8}),('switch',742,{'lamps':[1]})],211)
a=np.array(Image.open(O+'wall_machine_21.png')) # the line that the water left, not over the door
for x in range(43,752): d=238-int(2*np.sin(x/29.)+1.5*np.sin(x/9.)); a[d:288,x,:3]=a[d:288,x,:3]*.82; a[d,x,:3]=a[d,x,:3]*.8
Image.fromarray(a).save(O+'wall_machine_21.png')
# 20: the officers ran the checkpoint from it.
machines(20,'hall_20_south','727a76','5a5f5d',[('evidence_boxes',60,{'foot':302}),('stash',100,{'what':'boxes','y':270,'holds':I('batteries','cloth')}),('fuse_wall',90,{'y':146}),('cable_reel',200,{'foot':304}),('generator',360,{}),('note',444,{'y':190,'title':'On the wall','text':note(20,'PD: nobody touches this without\na second officer at the door.\nThe spare plug is in the mail\nroom, with everything else.')}),
 ('folding_chairs',480,{'foot':302}),('switch_cabinet',620,{'foot':300}),('lamp',300,{'n':1,'on':True,'c':GREY,'f':.2}),('lamp',590,{'n':2,'c':GREY}),('switch',742,{'lamps':[1,2]})],201)

# --- the doors in the halls: the hall, the left edge of the door, and what stood in its way
DOOR_AT={'hall_26_west':(26,905,['Console1']),'hall_25_east':(25,1080,['Boxes1','LostShoe1']),'hall_23_east':(23,930,[]),'hall_21_east':(21,600,[]),'hall_20_south':(20,535,[])}
TITLE={26:('MAIN ELECTRICAL','Main electrical room')} # over the door, and what E says
def add_door(hall_name,floor,x,away):
    sign,where=TITLE.get(floor,(None,'Machine room'))
    f=G+f'scenes/{hall_name}.tscn'; t=open(f).read()
    for n in away: t=re.sub(r'\[node name="%s" .*?(?=\n\[node|\Z)'%n+r'\n?','',t,flags=re.S)
    t=re.sub(r'\[ext_resource [^\n]*id="machine\d"\]\n','',t); t=re.sub(r'\[node name="(?:DoorMachine\w*|ToMachine|FromMachine)" .*?(?=\n\[node|\Z)'+r'\n?','',t,flags=re.S)
    ids={'door':('Texture2D','art/door.png'),'pixel_text':('Script','scripts/pixel_text.gd'),'pixel_light':('Script','scripts/pixel_light.gd'),'room_door':('Script','scripts/room_door.gd')}
    use={k:f'ExtResource("machine{i}")' for i,k in enumerate(ids)}
    k=t.index('[ext_resource'); t=t[:k]+''.join(f'[ext_resource type="{a}" path="res://{b}" id="machine{i}"]\n' for i,(a,b) in enumerate(ids.values()))+t[k:]
    def node(name,typ,**p): return f'[node name="{name}" type="{typ}" parent="."]\n'+''.join(f'{a} = {val(b)}\n' for a,b in p.items())+'\n'
    new=node('DoorMachine','Sprite2D',visibility_layer=1,texture=use['door'],centered=False,position=V(x,143))
    new+=node('DoorMachineNumber','Node2D',visibility_layer=1,position=V(x+74,187),script=use['pixel_text'],text=Q('POWER' if sign else 'TECH'),color=C('191c22'),pixel_size=1)
    if sign: new+=node('DoorMachineSign','Node2D',visibility_layer=1,position=V(x+29-(len(sign)*4-1)//2,132),script=use['pixel_text'],text=Q(sign),color=C('d9b45a'),pixel_size=1)
    new+=node('DoorMachineLock','ColorRect',visibility_layer=5,offset_left=x+47.0,offset_top=209.0,offset_right=x+51.0,offset_bottom=214.0,color=C('8fc0bd'))
    new+=node('DoorMachineLockGlow','Node2D',position=V(x+49,211),script=use['pixel_light'],kind=1,color=Raw('Color(0.35, 1, 0.95, 1)'),energy=0.7,reach=7.0,needs_power=False)
    new+=node('ToMachine','Node2D',visibility_layer=1,position=V(x+29,200),script=use['room_door'],where=where,leads_to=path(f'machine_{floor}'),arrive_at='WayIn',label_at=V(0,-48))
    new+=node('FromMachine','Marker2D',position=V(x+29,316))
    new+=node('DoorMachineGap','Node2D',position=V(x+29,291),script=use['pixel_light'],kind=2,color=Raw('Color(0.86, 0.97, 1, 1)'),energy=1.2,width=56.0,needs_power=False,switched_on=False)
    k=t.index('[node name="LightSwitch"'); open(f,'w').write(t[:k]+new+t[k:])
    p=G+f'art/wall_{hall_name}.png'; a=np.array(Image.open(p).convert('RGBA')); w=Wall.__new__(Wall); w.R=a[...,:3].copy(); w.door(x); a[...,:3]=w.R; Image.fromarray(a).save(p)
for h,(f_,x_,away) in DOOR_AT.items(): add_door(h,f_,x_,away); print('door in',h)
# The old generators, which these rooms replace.
for n,gone in(('stairs_26',['Generator','NoteGenerator']),):
    f=G+f'scenes/{n}.tscn'; t=open(f).read()
    for one in gone: t=re.sub(r'\[node name="%s" .*?(?=\n\[node|\Z)'%one+r'\n?','',t,flags=re.S)
    open(f,'w').write(t)
# outlets, as everywhere else
src=open(HERE+'outlets.py').read(); src=re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and",'for f in ['+','.join(f"G+'scenes/machine_{n}.tscn'" for n in(26,25,23,22,21,20))+"] if 'duct' not in f and",src,flags=re.S); exec(compile(src,'outlets','exec'),{'__name__':'__main__','HERE':HERE})
