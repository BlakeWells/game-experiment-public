"""The rest of the school uniform: navy blazer with gold buttons, light blue shirt, striped tie, and tall dark boots.

    python3 source_art/school/blazer.py        after school.py

drawn_blazer.png is what PixelLab made (edit-image-pixen, a finished figure at the left of each sheet), laid out like all sheets
of clothes: the blazer green, so that it can be told apart. Pictures that are not drawn yet have the short jacket of "suit" in
the same colours. The boots are made here, out of the shoes and the leggings above them. It writes
art/clothes/w_school_blazer.png and w_school_boots.png.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [os.path.join(HERE, ".."), os.path.join(HERE, "..", "suit"), HERE]
import builds as b
import school
import suit

NAVY = [(23, 28, 44), (32, 40, 62), (43, 53, 81), (57, 69, 101)]
BLUE = [(98, 118, 142), (138, 162, 188), (172, 194, 216)]
STRIPES = [(36, 44, 74), (206, 212, 220)]
GOLD = (206, 164, 74)
LEATHER = [(27, 21, 20), (46, 35, 31), (72, 55, 47)]
# Up to where the boots go, in pixels above the shoe.
SHAFT = 17


def striped(a, tie):
    ys, xs = np.nonzero(tie)
    a[ys, xs, :3] = np.array(STRIPES, np.uint8)[((ys + xs) // 2 % 3 == 2).astype(int)]


def blazer():
    drawn = np.array(Image.open(HERE + "/drawn_blazer.png").convert("RGBA"))
    sheet, old = b.sheet("w_shirt").copy(), b.sheet("w_suit")
    red = (sheet[..., 3] > 0) & (sheet[..., 0].astype(int) - sheet[..., 1] > 38) & ~b.is_skin(sheet)
    v = sheet[..., :3].max(-1).astype(float)
    cloth = (sheet[..., 3] > 0) & ~red & ~b.is_skin(sheet) & (v > 60)
    suit.toned(sheet, cloth, BLUE, 80, 200, v)
    striped(sheet, red)
    coat = old.copy()
    v = old[..., :3].max(-1).astype(float)
    suit.toned(coat, (old[..., 3] > 0) & (v > 27) & ~b.is_skin(old), NAVY, 28, 66, v)
    sheet[old[..., 3] > 0] = coat[old[..., 3] > 0]
    for i in b.FOUND:
        a = b.cell(drawn, i)
        if a[..., 3].any():
            tie = (1, 2, 3)
            done = suit.top_of(a, i, NAVY, [tie] * 3, "look_black_bob", BLUE, GOLD)
            striped(done, (done[..., :3] == tie).all(-1) & (done[..., 3] > 0))
            b.cell(sheet, i)[:] = done
    Image.fromarray(sheet).save(b.CLOTHES + "w_school_blazer.png")


def boots():
    legs, shoes = b.sheet("w_short_skirt"), b.sheet("w_short_shoes")
    out = shoes.copy()
    stocking = (legs[..., 3] > 0) & np.any([(legs[..., :3] == t).all(-1) for t in school.LEGGINGS], 0)
    line = (legs[..., 3] > 0) & (legs[..., :3] == school.INK).all(-1)
    for i in b.FOUND:
        shoe, a, o = b.cell(shoes, i), b.cell(legs, i), b.cell(out, i)
        leg = b.cell(stocking, i)
        if not leg.any():
            continue
        foot = shoe[..., 3] > 0
        grown = foot.copy()
        for _ in range(SHAFT):
            grown |= nd.binary_dilation(grown) & leg
        shaft = grown & leg & ~foot
        light = a[..., :3].max(-1).astype(float)
        o[shaft, 3] = 255
        suit.toned(o, shaft, LEATHER, 27, 50, light)
        top = shaft & nd.binary_dilation(leg & ~grown) # the rim of the shaft
        o[top, :3] = school.INK
        tone = shoe[..., :3].max(-1).astype(float)
        suit.toned(o, foot & (tone > 27), LEATHER, 28, 80, tone)
    Image.fromarray(out).save(b.CLOTHES + "w_school_boots.png")


if __name__ == "__main__":
    blazer()
    boots()
