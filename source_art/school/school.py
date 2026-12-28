"""The school uniform of the girl: a pleated skirt below the knee over dark leggings, and her shoes. Nothing is generated.

    python3 source_art/school/school.py

drawn.png (long skirt) and drawn_short.png are what PixelLab made (edit-image-pixen, a finished figure at the left of each sheet, so all look the same), laid out
like all sheets of clothes: the skirt magenta and the leggings blue, so that they can be told apart. Pictures that are not
drawn yet have ordinary trousers. It writes art/clothes/w_school_skirt.png, w_short_skirt.png and their shoes, and art/builds/teen.png: a
body that is shorter than that of the grown-ups, see Wardrobe.reshape and builds.py. Colours: the ramps below.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
sys.argv = sys.argv[:1]
import builds as b

INK = (18, 21, 26)
NAVY = [(24, 30, 44), (34, 43, 62), (46, 58, 82), (60, 74, 101)]
GREY = [(30, 32, 36), (48, 51, 56), (68, 72, 78), (90, 94, 100)]
# The short one was drawn too short: it is made this much longer, so that it ends just above the knee.
LONGER = 1.28
LEGGINGS = [(22, 22, 27), (31, 31, 37), (42, 42, 49)]
SHOES = [(30, 21, 20), (52, 35, 31), (78, 52, 43)]


def lower_half(a, i, whole=False):
    r, g, bl = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 127
    skirt = on & (r - g > 32) & (bl - g > 6) & (r > bl)
    skirt = nd.binary_opening(skirt, np.ones((2, 2)))
    parts, _ = nd.label(nd.binary_closing(skirt, np.ones((3, 3))))
    sizes = np.bincount(parts.ravel())
    sizes[0] = 0
    body = nd.binary_fill_holes(nd.binary_closing(parts == sizes.argmax(), np.ones((5, 5))))
    if whole: # also behind a hand, from one edge of the row to the other
        body = nd.binary_fill_holes(nd.binary_closing((sizes > 12)[parts], np.ones((5, 5))))
        across = np.arange(b.W)[None] * np.ones((b.H, 1))
        first = np.where(body, across, b.W).min(1)[:, None]
        last = np.where(body, across, -1).max(1)[:, None]
        body |= (across >= first) & (across <= last) & on
    legs = on & (bl - r > 26) & (bl > 60) & ~body
    # a strip of skin between hem and stocking is legging too
    bare = on & ~body & ~legs & b.is_skin(a)
    under = np.zeros_like(on)
    for y in range(1, 13):
        under[y:] |= body[:-y]
    over = np.zeros_like(on)
    for y in range(1, 13):
        over[:-y] |= legs[y:]
    legs |= bare & under & over
    top = np.nonzero(body.any(1))[0].min()
    dark = on & (a[..., :3].max(-1) < 62)
    line = dark & nd.binary_dilation(body | legs, np.ones((3, 3))) & (np.arange(b.H)[:, None] >= top - 1)
    # what is left at the end of the legs is a shoe
    rest = on & ~body & ~legs & (np.arange(b.H)[:, None] > top + 12)
    warm = rest & (r - g < 40) & (a[..., :3].max(-1) < 100)
    warm &= nd.binary_dilation(nd.binary_opening(warm, np.ones((3, 3))), np.ones((3, 3))) # not the line along a leg
    parts, many = nd.label(warm)
    shoes = np.zeros_like(on)
    for k in range(1, many + 1):
        one = parts == k
        if one.sum() > 18 and (nd.binary_dilation(one, np.ones((3, 3)), 2) & legs).any():
            shoes |= one
    shoes &= ~body
    return body, legs, line & ~shoes | nd.binary_dilation(legs, np.ones((3, 3))) & dark & ~shoes, shoes


def lengthened(a, body, line):
    """The skirt pulled down from its waist, over the leggings."""
    top, end = np.nonzero(body.any(1))[0][[0, -1]]
    skirt = body | line & nd.binary_dilation(body, np.ones((3, 3)))
    rows = top + ((np.arange(b.H) - top) / LONGER).astype(int)
    rows[:top] = np.arange(top)
    rows = np.minimum(rows, b.H - 1)
    pulled = skirt[rows]
    pulled[int(top + (end + 2 - top) * LONGER) + 1:] = False
    a = a.copy()
    a[pulled] = a[rows][pulled]
    return a, body[rows] & pulled, pulled & ~body[rows]


def uniform(picture, name, SKIRT, longer=()):
    drawn = np.array(Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), picture)).convert("RGBA"))
    skirts, shoes = b.sheet("w_slacks").copy(), b.sheet("w_dress").copy()
    for i in b.FOUND:
        a = b.cell(drawn, i)
        if not a[..., 3].any():
            continue
        body, legs, line, feet = lower_half(a, i, i in longer)
        if i in longer:
            a = a.copy()
            a[body & nd.binary_dilation(b.is_skin(a), np.ones((3, 3)), 2) & ~b.is_skin(a)] = (170, 10, 90, 255) # no second line round a hand
            line &= ~(body & nd.binary_dilation(b.is_skin(a), np.ones((3, 3)), 2))
            a, skirt, hem = lengthened(a, body, line)
            legs, feet, line = legs & ~skirt & ~hem, feet & ~skirt & ~hem, line & ~skirt | hem
            body = skirt
        put = b.cell(skirts, i)
        put[:] = 0
        v = a.astype(float)
        for where, tones, low, high in ((body, SKIRT, 90, 250), (legs, LEGGINGS, 60, 215)):
            c = np.clip((v[..., :3].max(-1) - low) / (high - low), 0, .999)
            c[a[..., 1].astype(int) > 90] = .5 # a hand is in front
            put[where, :3] = np.array(tones, np.uint8)[(c * len(tones)).astype(int)][where]
            put[where, 3] = 255
        inner = body & (a[..., :3].max(-1) < 62)
        put[inner, :3] = SKIRT[0]
        put[line] = INK + (255,)
        # Nothing may be open between shirt and hem: what a hand hid, and the waist below the shirt.
        rows = np.arange(b.H)[:, None]
        top, end = np.nonzero(body.any(1))[0][[0, -1]]
        around = (body | line) & (rows <= end)
        across = np.arange(b.W)[None] * np.ones((b.H, 1))
        left, right = np.where(around, across, b.W).min(1), np.where(around, across, -1).max(1)
        if i in longer: # no notch where a hand was: as wide as the skirt is both above and below it
            left = np.maximum(np.minimum.accumulate(left), np.minimum.accumulate(left[::-1])[::-1])
            right = np.minimum(np.maximum.accumulate(right), np.maximum.accumulate(right[::-1])[::-1])
        inside = (across >= left[:, None]) & (across <= right[:, None]) & (rows <= end)
        hips = b.cell(b.sheet("w_slacks"), i)
        waist = (hips[..., 3] > 0) & (rows < top + 10)
        free = put[..., 3] == 0
        filled = free & inside & (rows >= top)
        put[filled] = SKIRT[2] + (255,)
        if i in longer: # the outline follows the new edge, the old one becomes a fold
            edge = ~nd.binary_erosion(put[..., 3] > 0)
            near = nd.binary_dilation(filled, np.ones((3, 3)))
            put[near & line & ~edge & (rows < end)] = SKIRT[1] + (255,)
            put[filled & edge] = INK + (255,)
        free = put[..., 3] == 0
        put[free & waist] = SKIRT[1] + (255,)
        put[free & waist & (hips[..., :3].max(-1) < 27)] = INK + (255,)
        put = b.cell(shoes, i)
        put[:] = 0
        c = np.clip(v[..., :3].max(-1) / 80, 0, .999)
        put[feet, :3] = np.array(SHOES, np.uint8)[(c * 3).astype(int)][feet]
        put[feet, 3] = 255
        rim = feet & ~nd.binary_erosion(feet)
        put[rim, :3] = INK
    Image.fromarray(skirts).save(b.CLOTHES + f"w_{name}_skirt.png")
    Image.fromarray(shoes).save(b.CLOTHES + f"w_{name}_shoes.png")


def teen():
    """Rows are left out of head, trunk, thighs and shins, and below the chin a column or two on each side of the spine."""
    out = np.full(b.HEADS.shape[:2] + (3,), 128, np.uint8)
    for i, head in b.FOUND.items():
        chin, hip, foot = b.spine(i)
        stands = foot - chin > 85
        gone = [head.top + 3] + ([foot - n for n in (13, 18, 23, 28, 33)] + [hip + n for n in (8, 14, 20, 26)] + [chin + n for n in (10, 16, 22, 28, 34)] if stands else [foot - 14, foot - 20, chin + 12, chin + 18, chin + 24, chin + 30])
        rows = [y for y in range(b.H) if y not in gone]
        rows = np.array([-1] * (b.H - len(rows)) + rows)
        middle, xs = int(round(head.middle)), np.arange(b.W)
        put = b.cell(out, i)
        for y in range(b.H):
            narrow = 2 if stands and rows[y] > chin + 4 else 1 if stands and rows[y] > chin else 0
            from_x = xs + np.sign(xs - middle) * np.minimum(np.abs(xs - middle) // 5, narrow)
            bad = (from_x < 0) | (from_x >= b.W) | (rows[y] < 0)
            put[y, :, 0] = 128 + np.where(bad, 0, from_x) - xs
            put[y, :, 1] = np.where(bad, 0 if rows[y] < 0 else 128, np.clip(128 + rows[y] - y, 0, 255))
            if rows[y] < 0:
                put[y, :, 1] = np.clip(128 - y, 0, 255)
    Image.fromarray(out).save(b.GAME + "/art/builds/teen.png")


if __name__ == "__main__":
    uniform("drawn.png", "school", NAVY)
    uniform("drawn_short.png", "short", GREY, set(b.FOUND) - {78, 79, 187, 188, 189}) # those are the long one, it covers more
    teen()
