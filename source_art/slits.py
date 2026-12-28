"""Narrow windows above the toilet in bathrooms: the hole and its frame in the picture of the wall, and the two nodes in the
scene. Does nothing where there is one already: python3 source_art/slits.py flat_nurse flat_police ..."""
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

GAME = Path(__file__).resolve().parent.parent


def add_to(name):
    scene = GAME / "scenes" / (name + ".tscn")
    text = scene.read_text()
    if 'name="Slit"' in text:
        return
    x = int(float(re.search(r'\[node name="Toilet\w*" type="Sprite2D".*?position = Vector2\(([-\d.]+), ', text, re.S)[1])) - 4
    start = float((re.search(r"^start = ([-\d.]+)", text, re.M) or [0, 0])[1])
    file = GAME / "art" / ("wall_%s.png" % name)
    wall = np.array(Image.open(file).convert("RGBA"))
    at = int(x - start)

    def box(x0, y0, x1, y1, color):
        wall[y0:y1, at + x0:at + x1] = [int(color[i:i + 2], 16) for i in (0, 2, 4)] + [255]

    box(-5, 145, 49, 177, "191c22")
    box(-3, 147, 47, 175, "8d9396")
    box(-3, 147, 47, 148, "b8bdbf")
    box(-6, 175, 50, 179, "bdbfbd")
    box(-6, 178, 50, 179, "838a91")
    wall[151:171, at:at + 44] = 0
    Image.fromarray(wall).save(file)
    free = max(int(i) for i in re.findall(r'^\[ext_resource.*? id="\D*(\d+)"', text, re.M)) + 50
    ids = []
    for script in ("window_light", "slit_window"):
        known = re.search(r'path="res://scripts/%s\.gd" id="(\w+)"' % script, text)
        if not known:
            free += 1
            after = text.index("\n", text.rfind("[ext_resource")) + 1
            text = text[:after] + '[ext_resource type="Script" path="res://scripts/%s.gd" id="%d"]\n' % (script, free) + text[after:]
        ids.append(known[1] if known else free)
    text = text.rstrip("\n") + f'''

[node name="SlitLight" type="Node2D" parent="."]
script = ExtResource("{ids[0]}")
panes = PackedVector2Array({x}, {x + 44})
open = 0.3

[node name="Slit" type="Node2D" parent="."]
visibility_layer = 1
position = Vector2({x + 22}, 161)
script = ExtResource("{ids[1]}")
window = NodePath("../SlitLight")
label_at = Vector2(0, 26)
'''
    scene.write_text(text)


for one in sys.argv[1:]:
    add_to(one)
