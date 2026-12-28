"""Draws the rubbish that somebody stepped on: python3 trodden.py <game folder>
art/litter_<kind>_dent.png after the first step (only what takes two), art/litter_<kind>_flat.png when nothing is left of it.
Each letter is one pixel. The colours are those of the whole pieces."""
import sys
from PIL import Image

INKS = {
    "can": dict(w="e4ebee", g="aeb9bf", d="6d7980", c="e8dcc6", o="e0705c", r="b5483b", k="8a3229"),
    "bottle": dict(w="f3f1e8", b="86b3bd", d="517b86", l="e4e2d8", h="d2e8ec", t="3f9c98"),
    "box": dict(d="8f6b4e", t="cccabf", b="af8863", k="6b4f39"),
    "wood": dict(h="c79a68", b="9a7048", d="7d5836", k="63462c", s="e0bd8c"),
    "cup": dict(w="f8f6eb", g="cccabf", o="bf7655", k="9a5c42"),
    "paper": dict(w="f8f6eb", g="cccabf", d="8e8c84"),
    "peel": dict(y="c99956", d="8f6a38", k="5f4526"),
    "news": dict(b="656d77", g="cccabf", d="98968d"),
    "takeout": dict(r="925349", w="f8f6eb", g="cccabf", d="8f8d84"),
    "bag": dict(l="a2abb6", g="88929c", d="656e78"),
    "rag": dict(g="4d666e", d="3d525a", k="2c3c43"),
    "sock": dict(r="925349", g="cccabf", d="98968d"),
}
PICTURES = {
    "can_dent": """
www.......wwww
ggwoo...oorrgg
gwgrrrorrrrkgg
.gwrkccrrkrgg.
.ggrrrcrrkrgg.
..dddddddddd..""",
    "can_flat": """
..wwg.oorr.gww..
wggwrrkccrkrrggd
.dddkkdddkkdddd.""",
    "bottle_dent": """
hhhh....hhhh........
bblwh.hhwlbb.....ttt
bbllwbblllbbbhhbbttt
.bblldbllbbdbbb..ttt
..dddddddddd........""",
    "bottle_flat": """
...hhh....hhh.........
hbblwwhdblllbbhb..ttt.
.dddddbdddddddddd.tttt""",
    "box_dent": """
.....ttt..........
dddd.ttt....dddddd
dbbbdtttdddbbbbbbd
dbbbbtttbkbbbbbbbd
dbbbbbttkbbbbbbbd.
.ddddddtdddddddd..""",
    "box_flat": """
....d.....tt....dd....
.dbbbbdddbttkbbbbbdd..
dddddkddddttdddkdddddd""",
    "wood_dent": """
..hhhhhh......hhhhh.....
hhhhhhhhhs..shhhhhhhhhhh
bbbbbdbbbbsksbbbbbbdddbb
bbdddddbbbbkbbbdbbbbbbbb
kkkkkkkkkkk.kkkkkkkkkkkk""",
    "wood_flat": """
...........s..............
hhhhhhhhs.....s..shhhhhhhh
bbdddbbbbs..s...sbbbdddbbb
kkkkkkkkk..kk.s..kkkkkkkkk""",
    "cup_flat": """
......ww......gg
wwwwoowwkwwww.gg
gggkkkggkggggggg""",
    "paper_flat": """
...ww....w......
.wwwgwwwwwgwww..
ggdgggdggggdgggg""",
    "peel_flat": """
......y...........
.yyyyyydyyy..yyy..
yddkdddddkdddddkyy""",
    "news_flat": """
......gg........gg..
gbbbgggdgbbggdggggg.
.ddddgdddddddddgddgg""",
    "takeout_flat": """
...g........g.....
.wwwgwwrrwwwgwww..
wwgwwrrkrrwgwwwwg.
.gdgggrrggdggggdgg""".replace("k", "g"),
    "bag_flat": """
.....l.......l......
.gglggggldggggglgg..
gddggdddggddgggddggg""",
    "rag_flat": """
......g...........
.ggggggdgggggg.g..
gdkddggddkddggdddg""",
    "sock_flat": """
...............ggrr...
ggggdgggggdgggggdrr...
.dddddgddddddddddd....""",
}

for name, rows in PICTURES.items():
    rows = rows.strip("\n").split("\n")
    inks = INKS[name.split("_")[0]]
    sheet = Image.new("RGBA", (max(map(len, rows)), len(rows)))
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter != ".":
                sheet.putpixel((x, y), tuple(bytes.fromhex(inks[letter])) + (255,))
    sheet.save("%s/art/litter_%s.png" % (sys.argv[1].rstrip("/"), name))
