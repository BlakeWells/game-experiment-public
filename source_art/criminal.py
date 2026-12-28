"""What the criminal wears: a black balaclava on every picture of the head, and body armour cut like the police vest, without
the police. Also what lies in the bag and on the floor for both. No generations: python3 source_art/criminal.py"""
import glob
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heads import C, FH, FW, HEAD, HEADS, cell, empty, save, sheet
from scipy import ndimage as nd

KNIT = dict(l=(66, 70, 79), b=(44, 47, 54), s=(31, 33, 40), d=(20, 22, 27))
# Rows below the top of the hair that stay open, for the eyes, and how far from the middle of a face seen from the front.
SLIT = range(8, 12)
SLIT_HALF = 6
# Seen from the side only so much of a face is open, counted from its front: further back come the temple and the ear.
SLIT_LONG = 9
# Where a hand is near the face, by clip and by picture.
HANDS_UP = ("breath", "low_breath", "hide_breath", "raise", "mouth", "drink", "climb", "cringe", "knock", "rail", "rest", "cut")
HAND_UP = ()
# So many rows from the top of the hair down there is only head, and the colours of skin and hair in the sheets of the tops.
FACE = 20
NAPE = 13
FLESH = np.array([(118, 86, 66), (169, 132, 102), (202, 168, 136), (214, 178, 150)])
# The same without the hair, seen from the back or the side, ends where the neck goes into the collar.
ENDS = 30


def knit(y, x, edge_front, edge_back, top):
    if y <= 1 or top:
        return "l" if (x + y) % 3 else "b"
    if edge_back or y in (7, 12):
        return "d" if y in (7, 12) else "s"
    if edge_front:
        return "s"
    return "s" if x % 3 == 0 else "b"


def is_flesh(a):
    return (a[..., 3] > 0) & (np.abs(a[..., None, :3].astype(int) - FLESH).sum(-1).min(-1) < 12)


def balaclava():
    out = empty()
    tops = [sheet(name) for name in ("black_hoodie", "tee_black")]
    for i, h in HEADS.items():
        if not h:
            continue
        a = cell(HEAD, i)
        q = cell(out, i)
        on = a[..., 3] > 0
        parts, many = nd.label(on, np.ones((3, 3)))
        ys, xs = np.nonzero(h.hair)
        mine = parts == np.bincount(parts[ys, xs]).argmax()
        if h.tilt:  # bent over the tap: rows run along the turned head
            turn = math.radians(44)
            fx, fy = math.cos(turn), math.sin(turn)
            sy, sx = np.nonzero(h.skin)
            forward, down = sx * fx + sy * fy, -sx * fy + sy * fx
            chin = down[forward > np.percentile(forward, 97) - 8].max()
            row = lambda y, x: round(-x * fy + y * fx - chin + 20)
        else:
            row = lambda y, x: y - h.top
        middle = int(round(h.cx))
        cover = np.zeros(on.shape, bool)
        rows = {}
        for y, x in zip(*np.nonzero(mine)):
            r = rows[y, x] = row(y, x)
            if r <= ENDS:
                cover[y, x] = True
        # Whatever skin or hair hangs together with the head but not with a hand: gone below the wool, a throat included.
        if not h.tilt and h.clip not in HANDS_UP:  # and what the tops themselves show of a neck
            rows_of_neck = slice(h.top + NAPE, h.top + 26)
            line = slice(h.x0 - 3, h.x1 + (-6 if h.clip == "step" else 4))
            for top in tops:
                cover[rows_of_neck, line] |= is_flesh(cell(top, i)[rows_of_neck, line])
        cover = nd.binary_closing(cover, np.ones((3, 3)), iterations=1) | cover
        for y, x in zip(*np.nonzero(cover)):
            r = row(y, x)
            line = np.nonzero(cover[y])[0]
            front, back = (line.max(), line.min()) if h.dir >= 0 else (line.min(), line.max())
            eyes = r in SLIT and not h.back and h.skin[y].any()
            if eyes:
                s = np.nonzero(h.skin[y])[0]
                from_front = s.max() - x if h.dir >= 0 else x - s.min()
                if s.min() <= x <= s.max() and (from_front < SLIT_LONG if h.dir != 0 else abs(x - middle) <= SLIT_HALF):
                    q[y, x] = a[y, x]
                    continue
            above = y == 0 or not cover[y - 1, x]
            both = h.dir == 0 and x in (front, back)
            q[y, x] = (*KNIT[knit(r, x, x == front or both, x == back or both, above)], 255)
    return out


def covered():
    """The head and the neck in black cloth: what is below a balaclava or a helmet with a gas mask. Whatever these leave free, such
    as an ear or the nape of somebody who looks back, is cloth and not skin. Hands that belong to the head's sheet stay."""
    for name in ("head", "neck"):
        s = sheet(name)
        for i, h in HEADS.items():
            if not h:
                continue
            a = cell(s, i)
            on = a[..., 3] > 0
            if name == "head":
                parts, many = nd.label(on, np.ones((3, 3)))
                ys, xs = np.nonzero(h.hair)
                on = parts == np.bincount(parts[ys, xs]).argmax()
            f = a[..., :3].astype(int)
            skin = on & (f.max(-1) > 60)
            light = f.max(-1)
            for shade, low in (("d", 60), ("s", 150), ("b", 205)):
                a[skin & (light >= low), :3] = KNIT[shade]
        save(s, name + "_covered")


def remains():
    """The tops were drawn with a head on, and in some pictures of all of them a part of that face, ear or hair still sticks out
    beside the head that lies over it: gone. Where a hand is up at the face nothing is touched."""
    for path in sorted(glob.glob(C + "*.png")):
        name = os.path.basename(path)[:-4]
        s = sheet(name)
        if s.shape != HEAD.shape or any(part in name for part in ("head", "hair", "balaclava", "helmet", "neck", "hand", "glove", "mask", "beard")):
            continue
        gone = 0
        for i, h in HEADS.items():
            if not h or h.tilt or h.clip in HANDS_UP or i in HAND_UP:
                continue
            a = cell(s, i)[:h.top + FACE]
            flesh = is_flesh(a)
            flesh[:, :max(0, h.x0 - 6)] = False
            flesh[:, h.x1 + 16:] = False
            flesh[h.top + NAPE:, h.x0 + 1:h.x1 - (6 if h.clip == "step" else 0)] = False  # below the ears that is the neck
            seen = flesh & (cell(HEAD, i)[:h.top + FACE, :, 3] == 0)
            if seen.any():
                gone += int(seen.sum())
                a[flesh] = 0
        if gone:
            save(s, name)
            print(name, gone)


def armour(name):
    a = sheet(name).copy()
    on = a[..., 3] > 0
    f = a[..., :3].astype(float)
    light = f.max(-1)
    grey = f.max(-1) - f.min(-1) < 40
    word = on & grey & (light > 110)  # the white letters on the chest and the back
    word = nd.binary_dilation(word) & on & grey
    value = f.mean(-1)
    for c, k in enumerate((1.02, 1.0, 0.9)):
        a[..., c] = np.where(on, np.clip(value * k * 0.95 + 3, 0, 255), 0)
    plain = np.array([44, 43, 39])
    a[word, :3] = plain
    return a


def things():
    icon = Image.new("RGBA", (26, 34))
    d = ImageDraw.Draw(icon)
    d.ellipse((2, 1, 23, 24), fill=KNIT["b"])
    d.polygon([(2, 13), (23, 13), (21, 32), (5, 32)], fill=KNIT["b"])
    d.arc((2, 1, 23, 24), 180, 320, fill=KNIT["l"], width=2)
    for x in range(5, 22, 3):
        d.line((x, 5, x, 31), fill=KNIT["s"])
    d.rounded_rectangle((5, 11, 20, 16), 2, fill=KNIT["d"])
    d.rounded_rectangle((6, 12, 19, 15), 2, fill=(12, 13, 16))
    d.line((5, 32, 21, 32), fill=KNIT["l"])
    icon.save(C + "icon_balaclava.png")
    small = Image.new("RGBA", (13, 8))
    d = ImageDraw.Draw(small)
    d.ellipse((0, 1, 12, 7), fill=KNIT["b"])
    d.line((2, 1, 8, 1), fill=KNIT["l"])
    d.line((4, 4, 9, 4), fill=KNIT["d"])
    small.save(C + "floor_balaclava.png")
    for kind in ("icon", "floor"):
        Image.fromarray(armour(kind + "_police_vest")).save(C + kind + "_body_armor.png")


def shelf_of_loot():
    """What was carried out of other people's flats, sorted. From the front, without outlines, like all furniture."""
    im = Image.new("RGBA", (112, 134))
    d = ImageDraw.Draw(im)
    box = lambda x, y, w, h, c: d.rectangle((x, y, x + w - 1, y + h - 1), fill="#" + c)
    box(0, 0, 4, 134, "4e555f"), box(108, 0, 4, 134, "3d434c"), box(0, 0, 1, 134, "626a74")
    for y in (34, 74, 112):
        box(0, y, 112, 4, "565f6a"), box(0, y, 112, 1, "79828b"), box(4, y + 4, 104, 2, "2a2f37")
    # Frames, leaning.
    box(8, 4, 34, 30, "8d7a4c"), box(8, 4, 34, 1, "b59a5c"), box(11, 7, 28, 24, "39505a"), box(11, 20, 28, 11, "4c5a48"), box(26, 11, 5, 5, "c9b98a")
    box(38, 10, 26, 24, "5b4334"), box(41, 13, 20, 18, "8f7f6a"), box(47, 16, 8, 12, "6a4a3a")
    box(70, 14, 20, 20, "2f343c"), box(72, 16, 16, 12, "11161b"), box(76, 30, 8, 2, "7fc98a")
    box(93, 8, 11, 26, "9a9da0"), box(93, 8, 3, 26, "bfc3c4"), box(96, 4, 5, 4, "9a9da0")
    # Candlesticks, a clock, boxes with rings and watches.
    box(10, 48, 4, 26, "b59a5c"), box(7, 71, 10, 3, "8d7a4c"), box(8, 46, 8, 3, "d3bd80")
    box(21, 52, 4, 22, "b59a5c"), box(18, 71, 10, 3, "8d7a4c"), box(19, 50, 8, 3, "d3bd80")
    box(32, 48, 24, 26, "5d4032"), box(32, 48, 24, 1, "7a5c46"), box(37, 52, 14, 14, "d6d5cf"), box(43, 54, 2, 6, "2a2d31"), box(43, 58, 5, 2, "2a2d31")
    box(62, 62, 42, 12, "3a2b34"), box(62, 62, 42, 1, "5b4450"), [box(66 + i * 8, 66, 4, 4, c) for i, c in enumerate(("d3bd80", "bfc3c4", "d3bd80", "7fa8b4", "d3bd80"))]
    # Laptops in a pile, a bag.
    for i, c in enumerate(("6b737b", "4b525b", "8d949b", "39404a", "6b737b")):
        box(8 + i % 2 * 2, 107 - i * 5, 38, 4, c), box(8 + i % 2 * 2, 107 - i * 5, 38, 1, "a2a9af")
    box(56, 90, 46, 22, "3b3f36"), box(56, 90, 46, 2, "565c4e"), box(66, 85, 24, 2, "2b2e28"), box(66, 85, 2, 6, "2b2e28"), box(88, 85, 2, 6, "2b2e28"), box(77, 94, 3, 14, "2b2e28")
    box(10, 120, 40, 14, "6a5a45"), box(10, 120, 40, 1, "86735a"), box(56, 118, 34, 16, "5a4c3a"), box(56, 118, 34, 1, "766450")
    im.save(ART + "loot_shelf.png")


def poster():
    im = Image.new("RGBA", (26, 34))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 25, 33), fill="#c9c3ae")
    d.rectangle((0, 0, 25, 0), fill="#dcd7c5")
    d.rectangle((3, 3, 22, 6), fill="#7d3a33")
    d.rectangle((6, 9, 19, 22), fill="#8b8f8c")
    d.rectangle((9, 11, 16, 19), fill="#3a3d44")
    d.rectangle((10, 14, 15, 15), fill="#c69a7d")
    d.rectangle((7, 20, 18, 22), fill="#3a3d44")
    for y, wide in ((25, 18), (28, 14), (30, 16)):
        d.rectangle((4, y, 4 + wide - 1, y), fill="#6e6a5e")
    d.rectangle((23, 31, 25, 33), fill=(0, 0, 0, 0))
    im.save(ART + "wanted_poster.png")


if __name__ == "__main__":
    ART = C + "../"
    shelf_of_loot()
    poster()
    remains()
    save(balaclava(), "balaclava")
    covered()
    for of in ("", "w_"):
        save(armour(of + "police_vest"), of + "body_armor")
    things()
