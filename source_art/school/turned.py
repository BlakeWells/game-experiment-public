"""Alice and Kathrine Vance once the Mimic has turned them: art/turned_alice_vance.png and art/turned_kathrine_vance.png.

    python3 source_art/school/turned.py

drawn_turned_*.png is what PixelLab made (edit-image-pixen, from the girls as they stand in the game), four pictures in a row:
stand, stand, reach, reach / walk x4 / run x4 / scream, scream, sink, sink. Empty places are made here out of the one before. Every
picture gets the same head, hung over to one side by a few degrees, and hands without color. They keep the school uniform with the
skirt as long as it is, over dark leggings, and nothing on them is torn or bloody. See TurnedDaughter.
"""
import os

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "..", "..", "art")
W, H = 140, 150
# The picture whose head everybody gets, and how many rows of it that is.
HEAD_OF, ROWS = 8, 23
# How far the head hangs over, by picture, in degrees. The others keep the one they have.
TILTS = {2: -24, 3: -30, 4: -14, 5: -22, 6: -12, 7: -26, 8: -8, 9: -16, 10: -8, 11: -18, 14: -26, 15: -48}
OWN = (0, 1, 12, 13)
WALK = (4, 5, 6, 7)


def cell(sheet, i):
    return sheet[i // 4 * H:i // 4 * H + H, i % 4 * W:i % 4 * W + W]


def box(a):
    ys, xs = np.nonzero(a[..., 3])
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def without_color(a):
    """Skin turns pale grey."""
    r, g, b = (a[..., k].astype(int) for k in range(3))
    skin = (a[..., 3] > 0) & (r > 125) & (r > g + 14) & (g > b + 8) & (b > 70)
    v = a[..., :3].mean(-1)
    a[skin, :3] = np.stack([v * 0.68, v * 0.72, v * 0.76], -1)[skin].astype(np.uint8)


def tidy(a, top, bottom):
    """The edge of the old collar that is left hanging in the air: runs of one or two pixels between top and bottom."""
    for x in range(W):
        column = a[:, x, 3] > 0
        y = top
        while y < bottom:
            if not column[y] or column[y - 1]:
                y += 1
                continue
            end = y
            while end < H and column[end]:
                end += 1
            if end - y <= 3:
                a[y:end, x] = 0
            y = end


def moved(head, angle):
    big = Image.new("RGBA", (64, 64))
    big.alpha_composite(head, (32 - head.width // 2, 40 - head.height))
    return big.resize((512, 512), 0).rotate(angle, center=(256, 304)).resize((64, 64), 0)


def turned(name):
    sheet = np.array(Image.open(f"{HERE}/drawn_turned_{name}.png").convert("RGBA"))
    first = cell(sheet, HEAD_OF)
    # Her sister's hands are better in these, and the clothes are the same.
    bodies = np.array(Image.open(f"{HERE}/drawn_turned_alice.png").convert("RGBA"))
    x0, y0, x1, _ = box(first)
    top = first[y0:y0 + ROWS].copy()
    hx = np.nonzero(top[..., 3].any(0))[0]
    head = Image.fromarray(top[:, hx.min():hx.max() + 1])
    out = np.zeros_like(sheet)
    for i in range(16):
        a = cell(bodies if i in WALK else sheet, i).copy()
        if not a[..., 3].any(): # a breath later: the upper half sinks by a pixel, the head by one more
            a = cell(out, i - 1).copy()
            y = box(a)[1]
            for rows in (slice(y, y + 60), slice(y + 1, y + 26)):
                part = a[rows].copy()
                a[rows] = 0
                to = slice(rows.start + 1, rows.stop + 1)
                part_on = part[..., 3] > 0
                a[to][part_on] = part[part_on]
            cell(out, i)[:] = a
            continue
        if i not in OWN:
            y = box(a)[1]
            xs = np.nonzero(a[y:y + ROWS - 6, :, 3])[1]
            middle = (xs.min() + xs.max() + 1) // 2
            near = slice(max(0, middle - 15), middle + 15)
            a[y:y + ROWS - 1, near] = 0
            im = Image.fromarray(a)
            im.alpha_composite(moved(head, TILTS[i]), (max(0, middle - 32), max(0, y + ROWS - 40)))
            a = np.array(im)
            tidy(a, y + ROWS - 10, y + ROWS + 3)
        without_color(a)
        cell(out, i)[:] = a
    Image.fromarray(out).save(f"{ART}/turned_{name}_vance.png")


for who in ("alice", "kathrine"):
    turned(who)
