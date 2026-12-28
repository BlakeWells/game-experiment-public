# The main maintenance room of the building, on floor 23, and its door in the south hall. Draws with the tools of floors_20_22.
#   python3 maintenance.py
# The tables in building.gd are written by hand and have to fit: doors are 29 right of their x.
import os, re, sys
HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(sys.argv[0]))), 'floors_20_22') + '/'
exec(open(HERE + 'rooms.py').read())
from PIL import ImageDraw

LETTERS = {'S': '111100111001111', 'I': '111010010010111', 'G': '111100101101111', 'N': '110101101101101', 'A': '010101111101101', 'L': '100100100100111',
    'F': '111100110100100', 'R': '110101110101101', 'E': '111100110100111'}


def flare_locker():
    """A narrow red cabinet on feet, with its name on the door."""
    w, h = 54, 118
    i = Image.new('RGBA', (w, h)); d = ImageDraw.Draw(i)
    box = lambda x0, y0, x1, y1, c: d.rectangle([x0, y0, x1 - 1, y1 - 1], fill='#' + c)

    def write(words, x, y, c):
        for letter in words:
            for k, on in enumerate(LETTERS[letter]):
                if on == '1':
                    box(x + k % 3, y + k // 3, x + k % 3 + 1, y + k // 3 + 1, c)
            x += 4
    box(0, 0, w, h - 5, '8e3a2e'); box(0, 0, w, 2, 'b8574a'); box(0, 2, 2, h - 5, 'a5483a'); box(w - 3, 2, w, h - 5, '6a2a22')
    for x in (4, w - 10):
        box(x, h - 5, x + 6, h, '23272e')
    box(5, 6, w - 6, h - 10, '5b231d'); box(6, 7, w - 7, h - 11, '983f33'); box(6, 7, w - 7, 8, 'b8574a')
    box(9, 14, w - 10, 34, 'd6d5cf'); box(9, 33, w - 10, 34, '9ea4a8')
    write('SIGNAL', 15, 17, '6a2a22'); write('FLARES', 15, 25, '6a2a22')
    for x in (15, 24, 33):  # three of them, as a picture for whoever cannot read
        box(x, 46, x + 5, 60, 'd6d5cf'); box(x, 42, x + 5, 46, 'd99a4e'); box(x + 2, 38, x + 3, 42, 'ffd9a0')
    box(w - 14, 66, w - 10, 78, '3d434c'); box(w - 14, 66, w - 10, 67, '9ea4a8'); box(w - 13, 72, w - 11, 74, '191c22')
    for y in (88, 92, 96):
        box(14, y, w - 15, y + 1, '6a2a22')
    for x, y in ((8, 101), (20, 104), (34, 84), (11, 62), (40, 40)):  # chipped paint
        box(x, y, x + 3, y + 1, '6a2a22'); box(x + 1, y + 1, x + 2, y + 2, '59636d')
    i.save(O + 'flare_locker.png')


flare_locker()
I = lambda *a: list(a)
STEEL = '7a8086'
room('maintenance_23', 'Main maintenance room', 23, 1420, 'hall_23_south', STEEL, [
    ('front', 70, {'at': 'FromMain', 'nail': False}), ('key_board', 166, {'y': 168}),
    ('look', 197, {'verb': 'Look at the keys', 'lines': ['A hook for every door in the building. The ones for 24 hang the wrong way round.'], 'y': 192}),
    ('lamp', 250, {'n': 1, 'c': COLD, 'f': .4}),
    ('work_table', 262, {'foot': 300}), ('laptop', 296, {'owner_name': 'Maintenance',
        'mails': ['City emergency office|Signal flares|One case of signal flares for every building over twenty floors. Keep it dry and closed, keep it where it will be lit, on the roof, and tell your residents where it is.',
            'E. Falk 2506|Re: Signal flares|Received. Red locker on the roof, between the air unit and the mast. I will not tell the residents. They would light them.',
            'E. Falk 2506|Re: Re: Signal flares|I have been asked to tell the residents.'],
        'files': ['Red locker|It stood in this room for one day. Then Kowal carried it up to the roof. Two nights later the lock was broken and two of the three flares were gone. The last one is still up there.',
            'Radio repeater|Every radio in the house goes through it. One RF power module in it, one spare on the shelf of parts. The police downstairs asked about the type. Theirs takes the same.',
            'Keys|Nobody has brought back the key to this room since the night shift. The lock is a good one. Four pins.']}),
    ('stash', 334, {'what': 'desk drawer', 'y': 278, 'holds': I('batteries', 'screwdriver'), 'reach': 24.0}), ('office_chair', 366, {'foot': 312}),
    ('note', 398, {'y': 184, 'title': 'Board in the maintenance room', 'text': 'FLOOR 23\nRED LOCKER on the ROOF:\nbroken open, 2 flares GONE.\nThe last one stays up there.\nHelicopters land for it.\n\nNone are kept down here.'}),
    ('file_cabinet', 426, {'foot': 300}), ('split', 480),
    ('steel', 492, 950), ('workbench', 536, {'foot': 300}), ('stash', 581, {'what': 'workbench', 'y': 276, 'holds': I('scrap_metal', 'slat', 'electric_scrap'), 'reach': 30.0}),
    ('lamp', 640, {'n': 2, 'c': COLD}), ('parts_shelf', 670), ('stash', 718, {'what': 'shelf of parts', 'y': 240, 'holds': I('electric_scrap', 'scrap_metal', 'batteries'), 'reach': 34.0, 'grab': V(40, 50)}),
    ('wire_rack', 768, {'y': 150}), ('cable_reel', 792, {'foot': 303}), ('lockers', 868, {'foot': 300}), ('stash', 906, {'what': 'lockers', 'y': 240, 'holds': I('work_gloves', 'matches'), 'reach': 32.0, 'grab': V(34, 50)}), ('split', 950),
    ('steel', 962, 1380), ('boiler', 984, {'foot': 300}), ('look', 1026, {'verb': 'Look at the boilers', 'lines': ['Cold. Something has been sleeping between them, on a bed of work gloves.'], 'y': 240, 'grab': V(40, 50)}),
    ('pipes_wall', 1078, {'y': 150}), ('pipe_stack', 1076, {'foot': 304}), ('lamp', 1150, {'n': 3, 'c': COLD, 'f': .6}), ('breaker', 1192, {'y': 160}),
    ('tool_shelf', 1263), ('stash', 1303, {'what': 'tool shelf', 'y': 240, 'holds': I('repair_kit', 'scrap_metal', 'electric_scrap'), 'reach': 30.0, 'grab': V(39, 50)}),
    ('switch', 146, {'lamps': [1]}), ('switch', 640, {'lamps': [2]}), ('switch', 1180, {'lamps': [3]}),
], 233, ground='565e62', gloom=.02)

# --- outlets, and the sides that inner doors swing to
only = "[G+'scenes/maintenance_23.tscn']"
for tool in ('doors', 'outlets'):
    src = open(HERE + tool + '.py').read().replace("glob.glob(G+'scenes/apt_*.tscn')", only)
    if tool == 'outlets':
        src = re.sub(r"for f in sorted\(glob.*?if 'duct' not in f and", 'for f in ' + only + " if 'duct' not in f and", open(HERE + tool + '.py').read(), flags=re.S)
    exec(compile(src, tool, 'exec'), {'__name__': '__main__', 'HERE': HERE})


# --- the door in the south hall: the same as that of 2308, further left
AT, LIKE = 1080, 250
file = O + 'wall_hall_23_south.png'
wall = np.array(Image.open(file).convert('RGBA'))
for x0, x1, y0, y1 in ((-5, 63, 137, 292), (71, 93, 184, 195), (75, 87, 206, 224)):
    wall[y0:y1, AT + x0:AT + x1] = wall[y0:y1, LIKE + x0:LIKE + x1]
Image.fromarray(wall).save(file)
hall_file = G + 'scenes/hall_23_south.tscn'
t = open(hall_file).read()
if 'DoorMain' not in t:
    id_of = lambda name: re.search(r'path="res://%s"[^\n]*id="([^"]+)"' % re.escape(name), t)[1]
    block = lambda name: re.search(r'\[node name="%s" .*?(?=\n\[node |\Z)' % name, t, re.S)[0]
    new = ''
    t = t.replace(block('HandSlide'), re.sub(r'position = Vector2\(\d+', 'position = Vector2(1006', block('HandSlide')))  # it was where the door is
    for name in ('Door2308', 'Door2308Number', 'Door2308Lock', 'Door2308LockGlow', 'To2308', 'From2308', 'Door2308Gap'):
        b = block(name).replace('2308', 'Main').replace('2308', 'Main')
        b = re.sub(r'position = Vector2\((\d+)', lambda m: 'position = Vector2(%d' % (AT + 29 if name == 'To2308' else int(m[1]) - LIKE + AT), b)
        b = re.sub(r'(offset_(?:left|right) = )([\d.]+)', lambda m: '%s%.1f' % (m[1], float(m[2]) - LIKE + AT), b)
        if name == 'Door2308Number':
            b = b.replace('text = "Main"', 'text = "MAIN"')
        if name == 'To2308':
            b = b.replace('scenes/apt_Main.tscn', 'scenes/maintenance_23.tscn').replace('where = "Go in"', 'where = "Main maintenance room"')
            b = re.sub(r'pins = \d+', 'pins = 4', re.sub(r'sturdy = \d+', 'sturdy = 8', b))
            b = b.replace('\nleaf =', '\nlocked_line = "\\"Main maintenance\\". Locked, and the key is not on any hook out here."\nleaf =')
        new += b.rstrip('\n') + '\n\n'
    t = t.replace('[node name="Door2308" ', new + '[node name="Door2308" ', 1)
    open(hall_file, 'w').write(t)
