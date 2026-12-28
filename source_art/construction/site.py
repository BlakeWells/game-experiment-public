"""Draws and writes the construction site above floor 26: scenes/site_west.tscn and scenes/site_north.tscn with their walls, the
hanging sheets, the card reader and the icon of the roof card. Also gives the room below the roof its stairs down instead of a hole.

python3 source_art/construction/site.py      The things in it come from pieces.py. The ways between the places stand in scripts/building.gd.
"""
import os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))) + "/"
HERE = ROOT + "source_art/floors_20_22/"
exec(open(HERE + "rooms.py").read().split("def stairwell(name,floor,parts)")[0])
from PIL import ImageDraw

TOP = 96 # below the bare slab
RAW, RAW_LIGHT, RAW_DARK, DUST = "7b7d7a", "8d8f8a", "5e605e", "9a978c"


class Site(Room):
    """Bare concrete: a slab above with its beams and loose cables, a raw floor, columns."""
    def __init__(s, w, seed):
        Room.__init__(s, w, RAW, seed, "4f5557"); b = s.box
        b(0, 0, w, TOP, "191c22"); b(0, 40, w, 74, RAW_DARK); s.speck(0, 40, w, 74, "525452", .08); b(0, 72, w, 74, "3a3c3c")
        for x in range(30, w, 150): b(x, 74, x + 26, TOP, "6a6c6a"); b(x, 74, x + 1, TOP, RAW_LIGHT); b(x + 24, 74, x + 26, TOP, "474948"); b(x, 94, x + 26, TOP, "3a3c3c")
        for x in range(56, w, 150): b(x, 74, x + 124, TOP, "24272c")
        s.wall_(0, w); s.ground()
    def wall_(s, x0, x1): # cast in boards, with the holes of the ties
        b = s.box; b(x0, TOP, x1, FT, RAW); s.speck(x0, TOP, x1, FT, s.tone(RAW, .93), .06); s.speck(x0, TOP, x1, FT, s.tone(RAW, 1.06), .03)
        for y in (150, 206, 262): b(x0, y, x1, y + 1, s.tone(RAW, .84)); b(x0, y + 1, x1, y + 2, s.tone(RAW, 1.07))
        for x in range(x0 + 60 - x0 % 60, x1, 60):
            b(x, TOP, x + 1, FT, s.tone(RAW, .86))
            for y in (124, 178, 234): b(x + 28, y, x + 31, y + 3, "3a3c3c")
        b(x0, 288, x1, FT, "2a2d31")
    def ground(s):
        s.box(0, FT, s.w, FB, "6b6c69"); s.speck(0, FT, s.w, FB, "62635f", .12); s.speck(0, FT, s.w, FB, DUST, .035); s.box(0, FT, s.w, FT + 1, "3a3c3c")
        for x in range(120, s.w, 240):
            for y in range(FT, FB): X = int(x - (y - FT) * .8); s.R[y, X:X + 1] = hx("4c4d4b")
    def column(s, x):
        s.box(x, TOP, x + 34, 296, "858783"); s.box(x, TOP, x + 3, 296, "9b9d97"); s.box(x + 28, TOP, x + 34, 296, "636562"); s.box(x - 2, 292, x + 36, 297, "4c4d4b")
        for y in range(TOP + 20, 290, 52): s.box(x + 3, y, x + 28, y + 1, "777975")
        s.box(x + 9, 170, x + 22, 171, "b8683a"); s.box(x + 9, 190, x + 22, 191, "b8683a"); s.box(x + 15, 171, x + 16, 190, "b8683a") # sprayed marks
    def studs(s, x0, x1, filled=()): # steel studs, black behind, some bays with insulation
        s.box(x0, TOP, x1, FT, "14171b"); n = 0
        for x in range(x0, x1 - 6, 44):
            if n in filled: s.box(x + 6, TOP + 6, min(x + 44, x1), 288, "9c7a6e"); s.speck(x + 6, TOP + 6, min(x + 44, x1), 288, "86675d", .2); [s.box(x + 6, y, min(x + 44, x1), y + 1, "7a5c53") for y in range(TOP + 40, 288, 48)]
            s.box(x, TOP, x + 6, FT, "8a939a"); s.box(x, TOP, x + 1, FT, "a9b1b6"); s.box(x + 5, TOP, x + 6, FT, "565d63"); n += 1
        s.box(x0, TOP, x1, TOP + 6, "8a939a"); s.box(x0, 286, x1, FT, "6d757b"); s.box(x0, 196, x1, 199, "6d757b")
    def blocks(s, x0, x1, rows): # a wall that nobody finished: grey blocks, stepped down at its end
        s.box(x0, TOP, x1, FT, "1a1d21")
        for j in range(rows):
            y = 280 - j * 12; end = x1 - max(0, j - 7) * 20
            for x in range(x0 - (j % 2) * 12, end, 24): a, c = max(x, x0), min(x + 23, end); k = .94 + .12 * s.rng.random(); s.box(a, y, c, y + 11, s.tone("80827e", k)) if c > a else None
            s.box(x0, y + 11, end, y + 12, "55574f")
    def boards_(s, x0, x1): # plasterboard: white sheets with filled joints
        s.box(x0, TOP, x1, 288, "a8a79f"); s.speck(x0, TOP, x1, 288, "9f9e96", .05)
        for x in range(x0 + 60, x1, 60):
            s.box(x - 5, TOP, x + 6, 288, "b9b8af"); s.box(x, TOP, x + 1, 288, "96958d")
            for y in range(TOP + 14, 286, 26): s.box(x - 9, y, x - 6, y + 2, "bcbbb2"); s.box(x + 7, y, x + 10, y + 2, "bcbbb2")
        s.box(x0, 196, x1, 200, "b9b8af"); s.box(x0, 288, x1, FT, "3a3c3c")
    def gap_to_sky(s, x0, x1): # where the front will be one day: only a cable and a net
        s.holes += [(x0, x1)]; s.box(x0 - 3, 114, x0, FT, "4c4d4b"); s.box(x1, 114, x1 + 3, FT, "4c4d4b"); s.box(x0 - 3, 112, x1 + 3, 116, "4c4d4b")
    def dark_end(s, a, d):
        for i in range(16): s.R[TOP:FT, a + d * i] = hx("0a0b0e") if i < 8 else hx("4c4d4b") if i < 14 else hx("191c22")
    def save(s, n):
        a = np.dstack([s.R, np.full((H, s.w), 255, np.uint8)])
        for x0, x1 in s.holes:
            a[116:FT, x0:x1, 3] = 0
            for y in range(246, FT - 2): # an orange net to the hip, and one sees through it
                for x in range(x0, x1):
                    if (x + y) % 8 == 0 or (x - y) % 8 == 0: a[y, x] = [*hx("a35a34"), 255]
            for y, c in ((206, "6d757b"), (244, "b8683a"), (245, "8c4c2a"), (FT - 2, "4c4d4b"), (FT - 1, "3a3c3c")): a[y, x0:x1] = [*hx(c), 255]
            for x in range(x0 + 60, x1, 74): a[196:FT, x:x + 3] = [*hx("6d757b"), 255]; a[196:FT, x:x + 1] = [*hx("9aa2a8"), 255]
        Image.fromarray(a).save(O + n + ".png")


# --- the sheets that hang there -------------------------------------------------------------------------------------------
def sheet(name, w, h, c, seed, torn=14):
    r = np.random.default_rng(seed); a = np.zeros((h, w, 4), np.uint8); base = hx(c).astype(float)
    fold = np.interp(np.arange(w), np.arange(0, w + 12, 12), r.uniform(.8, 1.12, len(np.arange(0, w + 12, 12)))); low = np.interp(np.arange(w), np.arange(0, w + 9, 9), r.uniform(0, torn, len(np.arange(0, w + 9, 9))))
    for x in range(w): e = int(h - low[x]); a[:e, x, :3] = (base * round(fold[x] * 9) / 9).clip(0, 255); a[:e, x, 3] = 255; a[max(e - 2, 0):e, x, :3] = (base * .62).astype(np.uint8)
    a[0:3] = [*(base * .6).astype(np.uint8), 255]
    for x in range(6, w, 24): a[1:5, x:x + 3] = [*hx("aab4bd"), 255]
    for y in (h // 3, 2 * h // 3): m = a[y, :, 3] > 0; a[y, m, :3] = (a[y, m, :3] * .88).astype(np.uint8)
    Image.fromarray(a).save(O + name + ".png")


def small(name, w, h, f, to=O):
    i = Image.new("RGBA", (w, h)); d = ImageDraw.Draw(i); f(lambda x0, y0, x1, y1, c: d.rectangle([x0, y0, x1 - 1, y1 - 1], fill="#" + c)); i.save(to + name + ".png")


def reader(b):
    b(0, 0, 14, 24, "23272e"); b(1, 1, 13, 23, "3d454e"); b(1, 1, 13, 2, "59636d"); b(3, 9, 11, 11, "12151a"); b(3, 13, 11, 20, "2b3138"); [b(4 + i * 3, 14 + j * 2, 5 + i * 3, 15 + j * 2, "59636d") for i in range(3) for j in range(3)]


def card(b):
    b(1, 0, 33, 22, "16243c"); b(0, 1, 34, 21, "16243c"); b(1, 1, 33, 21, "2c456f"); b(1, 14, 33, 18, "c9ccc6"); b(4, 4, 11, 11, "b59a5c"); b(6, 5, 9, 10, "8a7442"); b(14, 4, 30, 6, "8fa6c8"); b(14, 8, 25, 10, "8fa6c8"); b(1, 1, 33, 2, "4a6796")


def ply(b): # the front of a sheet of plywood, for the hoarding once it is down
    b(0, 4, 96, 12, "8e6c4a"); b(0, 4, 96, 6, "b08a62"); b(6, 0, 90, 5, "a07c56"); b(10, 0, 12, 12, "6d4a36"); b(80, 2, 82, 12, "6d4a36")


sheet("site_tarp_blue", 104, 150, "4e6675", 3); sheet("site_tarp_grey", 86, 128, "7d827f", 4, 26); sheet("site_plastic", 70, 176, "8f9a9c", 5, 8)
small("card_reader", 14, 24, reader); small("icon_roof_card", 34, 22, card, O + "clothes/"); small("floor_roof_card", 10, 3, lambda b: (b(0, 0, 10, 3, "2c456f"), b(0, 1, 10, 2, "c9ccc6")), O + "clothes/"); small("site_ply_down", 96, 12, ply)


# --- the two places -------------------------------------------------------------------------------------------------------
HANG = Raw('SubResource("hang")')
def start(name, w, **more):
    s = Scene(); s.rnd = np.random.default_rng(w)
    s.node(name.title().replace("_", ""), "Node2D", None, visibility_layer=15, script=s.G("level"), place_name="Construction site", floor_number=27, width=float(w), window_top=116.0, ceiling=float(TOP), city_y=112.0,
        reflection=.12, haze=1.5, lamps_work_by_day=True, power=False, **more)
    s.spr("Wall", "wall_" + name, 0, 0); return s


def prop(s, name, tex, x, foot=300, layer=1, **k): s.spr(name, tex, x, foot - size(tex)[1], layer, **k)


def lamp(s, n, x, **k): # a bare work lamp on the generator
    s.spr(f"SiteLamp{n}", "work_lamp", x, 206 + 94 - size("work_lamp")[1]); s.light(f"SiteLamp{n}Light", x + 22, 214, color=Raw("Color(1, 0.86, 0.62, 1)"), kind=1, energy=.95, reach=170.0, **k)


def bulb(s, n, x, **k): # and bulbs on a cable below the slab
    s.scr(f"Cord{n}", x, 74, 1, 40, "14171b"); s.node(f"Bulb{n}", "ColorRect", ".", ["needs_power"], visibility_layer=5, offset_left=x - 2.0, offset_top=114.0, offset_right=x + 3.0, offset_bottom=119.0, color=Raw("Color(1, 0.86, 0.6, 1)"))
    s.light(f"Bulb{n}Light", x, 117, color=Raw("Color(1, 0.8, 0.52, 1)"), energy=.85, reach=330.0, shine=N(f"Bulb{n}"), **k)


def finish(s, name, w):
    s.save(name); f = ROOT + f"scenes/{name}.tscn"; t = open(f).read()
    n = 1 + max(int(i) for i in re.findall(r' id="(\d+)"\]', t))
    t = t.replace("\n[sub_resource", f'[ext_resource type="Shader" path="res://shaders/hang.gdshader" id="{n}"]\n\n[sub_resource type="ShaderMaterial" id="hang"]\nshader = ExtResource("{n}")\n\n[sub_resource', 1)
    open(f, "w").write(t)


def west():
    name, W_ = "site_west", 1700; w = Site(W_, 271)
    w.studs(330, 600, (1, 2, 4)); w.blocks(690, 1010, 15); w.boards_(1080, 1390); w.studs(1430, 1640, (0, 3))
    for x in (290, 1020, 1396): w.column(x)
    w.box(0, 0, 40, H, "191c22"); w.box(40, TOP, 43, FB, "4c4d4b"); w.dark_end(W_ - 1, -1)
    w.box(76, 300, 136, 334, "0a0b0e"); w.box(74, 298, 138, 300, "8b9390"); w.box(74, 334, 138, 336, "8b9390"); w.box(74, 298, 76, 336, "6b7577"); w.box(136, 298, 138, 336, "6b7577") # down to the stairs
    w.save("wall_" + name)
    s = start(name, W_, walk_from=66.0, walk_to=float(W_ - 14), gloom=.015, right_to=path("site_north"), near_things=["cable 520", "pipe 1260"])
    s.use("DownVent", "high_vent", 106, 304, leads_to=path("stairs_26"), arrive_at="FromAbove", above=True, label_at=V(0, -60), grab=V(34, 26)); s.spot("FromVent", 150)
    s.text("Number", "27", 176, 140, "b8683a", 7)
    prop(s, "Cones", "site_cones", 150, 298); prop(s, "Drywall", "site_drywall", 340); prop(s, "Insulation", "site_insulation", 474)
    s.use("NoteSite", "note", 256, 196, title="Site rules, floor 27", text="HARD HATS. ALWAYS.\\nThe slab on the north side is\\nopen. Use the beam or put\\nboards down.\\nLamps run on our generator.\\nIt needs its own spark plug.\\nLock the hoarding at night,\\ntenants keep coming up.")
    s.use("Hoarding", "hoarding", 634, 0)
    prop(s, "Bricks", "site_bricks", 700); prop(s, "Mixer", "site_mixer", 800, 302); prop(s, "Cement", "site_cement", 890); prop(s, "Barrow", "site_barrow", 668, 336, 3)
    prop(s, "Scrap", "site_rebar", 1070, 299); s.use("Stash1", "stash", 1136, 276, what="pile of steel", holds=["scrap_metal", "scrap_metal"], reach=34.0, label_at=V(0, -30), grab=V(60, 20))
    prop(s, "Saw", "site_table_saw", 1210); s.use("Stash2", "stash", 1257, 252, what="table saw", holds=["slat", "slat", "screwdriver"], reach=34.0, label_at=V(0, -50), grab=V(44, 34))
    prop(s, "Buckets", "site_buckets", 1318); prop(s, "Hooks", "site_hooks", 1450, 286); s.use("Stash3", "stash", 1492, 230, what="work clothes", holds=["work_gloves", "hi_vis", "n95"], reach=34.0, label_at=V(0, -54), grab=V(42, 50))
    s.spr("Plastic1", "site_plastic", 1556, 98, 1, material=HANG); s.spr("Plastic2", "site_plastic", 606, 98, 1, material=HANG)
    s.spr("Alarm", "alarm_lamp", 53, 110); s.light("AlarmGlow", 60, 118, kind=1, color=Raw("Color(1, 0.5, 0.2, 1)"), energy=.55, reach=96.0, needs_power=False)
    bulb(s, 1, 430, switched_on=True); bulb(s, 2, 900, switched_on=True, flicker=.4); bulb(s, 3, 1290, switched_on=True)
    s.use("LookMixer", "look_at", 838, 250, verb="Look into the mixer", lines=["The last load went hard in there. Nobody came back to wash it out.", "There is a boot in it. Only a boot."], reach=30.0, grab=V(36, 40), label_at=V(0, -56))
    s.spot("FromRight", W_ - 77); s.litter(180, 580, ["cup", "paper", "can", "rag"]); s.litter(760, 1600, ["takeout", "cup", "bottle", "paper", "box"]); finish(s, name, W_)


def north():
    name, W_ = "site_north", 2100; w = Site(W_, 272)
    for x0, x1 in ((90, 330), (384, 624), (700, 940), (994, 1234), (1734, 2010)): w.gap_to_sky(x0, x1)
    for x in (342, 640, 954, 1246): w.column(x)
    w.blocks(1284, 1480, 16); w.box(1480, TOP, 1734, FT, RAW); w.wall_(1480, 1731); w.column(1480 - 40 + 6); w.dark_end(0, 1)
    w.box(W_ - 40, 0, W_, H, "191c22"); w.box(W_ - 43, TOP, W_ - 40, FB, "4c4d4b"); w.box(1586 - 6, 126, 1586 + 82, 292, "3a3c3c")
    w.save("wall_" + name)
    s = start(name, W_, walk_from=14.0, walk_to=float(W_ - 70), gloom=.03, city_x=300.0, daylight=.8, glazed=False, left_to=path("site_west"), near_things=["cable 860", "cable 1500", "pipe 1330"])
    s.node("Sky1", "Node2D", ".", script=s.G("window_light"), panes=Raw("PackedVector2Array(196, 330, 384, 624)"), open=1.0)
    s.node("Sky2", "Node2D", ".", script=s.G("window_light"), panes=Raw("PackedVector2Array(700, 852, 994, 1234)"), open=1.0)
    s.node("Sky3", "Node2D", ".", script=s.G("window_light"), panes=Raw("PackedVector2Array(1734, 2010)"), open=1.0)
    s.spot("FromLeft", 77)
    s.spr("Tarp1", "site_tarp_blue", 92, 114, 1, material=HANG); s.spr("Tarp2", "site_tarp_grey", 856, 114, 1, material=HANG)
    prop(s, "Panes", "site_panes", 210, 302); prop(s, "Barrier1", "site_cones", 386, 299)
    s.use("Gap", "floor_gap", 522, 0)
    prop(s, "Barrier2", "site_cones", 640, 299); prop(s, "Scaffold", "site_scaffold", 716, 300); prop(s, "Gas", "site_gas_bottles", 874); prop(s, "Compressor", "site_compressor", 1000); s.use("Stash1", "stash", 1046, 270, what="compressor", holds=["electric_scrap"], reach=30.0, label_at=V(0, -40), grab=V(44, 28))
    s.use("Generator", "generator", 1170, 274)
    prop(s, "Plans", "site_plan_table", 1286); s.use("Stash2", "stash", 1348, 262, what="table with the plans", holds=["cigarettes", "batteries", "water", "beans"], reach=36.0, label_at=V(0, -56), grab=V(60, 36))
    s.use("NotePlans", "note", 1424, 196, title="From the site office", text="ROOF ACCESS\\nThe roof door is on a card\\nlock since Monday. There is\\nonly one card left.\\nIt went to the NYPD post on\\nfloor 20, Lt. Kowalski.\\nAsk them. A crowbar does\\nnothing to that frame.")
    s.spr("DoorUp", "stair_door", 1586, 132); s.use("ToRoofAccess", "room_door", 1624, 200, where="Go up to the roof door", leads_to=path("roof_access"), arrive_at="FromSite", grab=V(38, 80), mark_at=V(22, 43), label_at=V(0, -50)); s.spot("FromAbove", 1624)
    s.spr("Sign", "exit_sign", 1615, 112); s.light("Glow", 1624, 119, kind=1, color=Raw("Color(0.12, 0.62, 0.42, 1)"), energy=.62, reach=60.0, needs_power=False)
    s.text("SignRoof", "ROOF", 1676, 150, "b8683a", 2)
    prop(s, "Toilet", "site_toilet", 1490, 300); s.use("LookToilet", "look_at", 1532, 220, verb="Try the toilet", lines=["Locked. From inside.", "I knock. Something in there knocks back, just as often."], reach=26.0, grab=V(38, 70), label_at=V(0, -60))
    prop(s, "Skip", "site_skip", 1880, 300); s.use("Stash3", "stash", 1945, 262, what="rubble skip", holds=["slat", "scrap_metal", "glass_shard"], reach=44.0, label_at=V(0, -56), grab=V(62, 36))
    prop(s, "Pile", "site_rubble_pile", 1700, 334, 3)
    lamp(s, 1, 940, switched_on=True); bulb(s, 1, 480, switched_on=True, flicker=.3); bulb(s, 2, 1310, switched_on=True); bulb(s, 3, 1690, switched_on=True)
    s.litter(120, 480, ["cup", "paper", "rag"]); s.litter(660, 1560, ["takeout", "can", "paper", "cup", "bottle"]); finish(s, name, W_)


# --- the room below the roof: stairs come up behind a door now, and the lock is electric ------------------------------------
def room_below():
    f = O + "wall_roof_access.png"; a = np.array(Image.open(f)); a[296:338, 72:140] = a[296:338, 72 + 90:140 + 90]; Image.fromarray(a).save(f)
    f = ROOT + "scenes/roof_access.tscn"; t = open(f).read()
    if 'name="ToSite"' in t: return
    cut = lambda t, n: re.sub(r'\[node name="%s".*?\n\n(?=\[node|\Z)' % n, "", t, flags=re.S)
    ids = {m[1]: m[2] for m in re.finditer(r'path="res://([^"]+)" id="([^"]+)"', t)}; door, sign, light = ids["art/stair_door.png"], ids["art/exit_sign.png"], ids["scripts/pixel_light.gd"]
    t = cut(t, "Straps"); t = t.replace("straps = NodePath(\"../Straps\")\n", 'kept_by = "card"\nreader = Vector2(54, 2)\n')
    t = re.sub(r'\[node name="DownVent".*?\n\n', f'''[node name="DownDoor" type="Sprite2D" parent="."]
visibility_layer = 1
texture = ExtResource("{door}")
centered = false
position = Vector2(64, 132)

[node name="ToSite" type="Node2D" parent="."]
visibility_layer = 1
position = Vector2(102, 200)
script = ExtResource("room_door")
where = "Go down to the site"
leads_to = "res://scenes/site_north.tscn"
arrive_at = "FromAbove"
grab = Vector2(38, 80)
mark_at = Vector2(22, 43)
label_at = Vector2(0, -50)

''', t, count=1, flags=re.S)
    t = t.replace('[node name="FromVent" type="Marker2D" parent="."]\nposition = Vector2(150, 316)', '[node name="FromSite" type="Marker2D" parent="."]\nposition = Vector2(102, 316)')
    t = t.replace('path="res://scripts/high_vent.gd" id="3"', 'path="res://scripts/room_door.gd" id="room_door"').replace(re.search(r'\[ext_resource[^\n]*door_straps[^\n]*\n', t)[0], "")
    t = re.sub(r'text = "DAY 1\. The soldiers.*?"\n', 'text = "DAY 1. The door wants a\\\\ncard. The sergeant had it.\\\\nHe went down to 20 to get\\\\nthe others and told me to\\\\nwait right here.\\\\n\\\\nDAY 3. He knocks. He has\\\\nno card, he says."\n', t, flags=re.S)
    t = t.replace("floor_number = 26", "floor_number = 27"); open(f, "w").write(t)
    f = ROOT + "scenes/roof.tscn"; t = open(f).read(); t = t.replace("floor_number = 26", "floor_number = 0");  t = t.replace('leads_to = "res://scenes/roof_access.tscn"\n', 'leads_to = "res://scenes/roof_access.tscn"\nkept_by = "card"\nreader = Vector2(54, 2)\n', 1); open(f, "w").write(t)
    f = ROOT + "scenes/stairs_26.tscn"; t = open(f).read(); t = t.replace("res://scenes/roof_access.tscn", "res://scenes/site_west.tscn"); open(f, "w").write(t)


west(); north(); room_below()
