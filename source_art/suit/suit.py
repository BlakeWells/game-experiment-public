"""Tailored suits: jacket, shirt and tie as one top, and trousers of the same cloth. Nothing is generated.

    python3 source_art/suit/suit.py

drawn.png is what PixelLab made (edit-image-pixen, a finished figure at the left of each sheet), laid out like all sheets of
clothes: the jacket green and the trousers blue, so that they can be told apart. Pictures that are not drawn yet have the old
short jacket. It writes art/clothes/charcoal_suit.png, black_suit.png and charcoal_trousers.png; the black one goes with
"slacks". Another colour: a line in SUITS.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
sys.argv = sys.argv[:1]
import builds as b
import looks

INK = (18, 21, 26)
# Cloth from dark to light, and the tie.
SUITS = {
    "charcoal_suit": ([(36, 41, 50), (51, 57, 68), (67, 74, 87), (84, 92, 106)], [(70, 24, 32), (104, 34, 44), (132, 48, 56)]),
    "black_suit": ([(22, 23, 28), (31, 32, 38), (42, 43, 50), (55, 57, 65)], [(20, 20, 24), (30, 30, 35), (44, 44, 50)]),
}
SHIRT = [(112, 118, 126), (160, 166, 172), (196, 200, 204)]


def toned(a, where, tones, low, high, by):
    share = np.clip((by[where] - low) / (high - low), 0, .999)
    a[where, :3] = np.array(tones, np.uint8)[(share * len(tones)).astype(int)]


def top_of(a, i, cloth, tie, look="look_grey", shirt=SHIRT, gold=None):
    r, g, bl = (a[..., k].astype(int) for k in range(3))
    on = a[..., 3] > 127
    head = b.cell(b.sheet(look), i)[..., 3] > 0
    ys = np.arange(b.H)[:, None]
    green = on & (g - r > 16) & (g - bl > 6)
    red = on & (r - g > 38) & (r - bl > 28) & (g < 62)
    brass = on & (r > 170) & (g > 120) & (r - bl > 105) if gold else np.zeros_like(on)
    parts, _ = nd.label(brass, np.ones((3, 3)))
    brass &= np.bincount(parts.ravel())[parts] < 9 # a button, not a hand in bright light
    skin = on & ~brass & (r - bl > 26) & (r > 105) & (r > g) & ~red & ~head
    blue = on & (bl - r > 40)
    white = on & (np.minimum(np.minimum(r, g), bl) > 118) & (np.ptp(a[..., :3].astype(int), axis=-1) < 36) & ~(head & (ys < b.FOUND[i].top + 21))
    white &= nd.binary_dilation(green | red | skin, np.ones((3, 3)), 4)
    body = green | red | white | skin | brass
    parts, _ = nd.label(nd.binary_dilation(body), np.ones((3, 3)))
    sizes = np.bincount(parts.ravel())
    sizes[0] = 0
    body &= parts == sizes.argmax()
    line = on & ~body & ~blue & ~head & nd.binary_dilation(body, np.ones((3, 3))) & (a[..., :3].max(-1) < 100)
    out = np.zeros_like(a)
    out[body | line] = a[body | line]
    low, high = 45, 200
    if gold and (green & body).any(): # some of those sheets came out darker than others
        middle = np.median(g[green & body])
        low, high = middle - 95, middle + 45
    toned(out, green & body, cloth, low, high, g)
    toned(out, red & body, tie, 50, 130, r)
    toned(out, white & body, shirt, 125, 235, g)
    if gold:
        out[brass & body, :3] = gold
    hand = skin & body
    looks.skin_tones(out, hand)
    out[line, :3] = INK
    out[body | line, 3] = 255
    return out


def trousers(cloth):
    a = b.sheet("slacks").copy()
    v = a[..., :3].max(-1).astype(float)
    where = (a[..., 3] > 0) & (v > 27)
    toned(a, where, cloth[:3], 28, 62, v)
    return a


if __name__ == "__main__":
    drawn = np.array(Image.open(HERE + "/drawn.png").convert("RGBA"))
    for name, (cloth, tie) in SUITS.items():
        sheet = np.array(b.sheet("shirt")).copy()
        old = b.sheet("suit")
        sheet[old[..., 3] > 0] = old[old[..., 3] > 0]
        for i in b.FOUND:
            a = b.cell(drawn, i)
            if a[..., 3].any():
                b.cell(sheet, i)[:] = top_of(a, i, cloth, tie)
        Image.fromarray(sheet).save(b.CLOTHES + name + ".png")
    Image.fromarray(trousers(SUITS["charcoal_suit"][0])).save(b.CLOTHES + "charcoal_trousers.png")
