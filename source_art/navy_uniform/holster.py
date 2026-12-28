#!/usr/bin/env python3
"""Steady hips for the drawn uniforms (navy_olive, navy_grey, swat): in the soldier's pictures the thigh holster had another
shape in every picture and the back of the hips had notches, so they twitched as somebody walked (the designer, 27 Dec: "the cops
legs stick out kinda weirdly", "that walking animation looks off").

    python3 source_art/navy_uniform/holster.py

Run it last, after outline.py and shading.py; it tells both that these pictures are finished. No generations.
Hips and near thigh get the outline of the plain trousers (hips.png: cargo.png with what the hands had hidden filled in by
ArmedLook._heal), the folds that were drawn there (folds.png), and one hip pouch and holster, those of the standing
soldier; the holster goes along with the near thigh. The far leg gets a tone darker. Again is safe.
"""
import json
import sys
from pathlib import Path

import numpy as np
from scipy import ndimage as nd
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from outline import ART, CLOTHES, INK, TALL, WIDE, cells, load, mark, sheet_of
from shading import DONE, OUTLINED, by_form

RAMPS = {"navy_olive": [(43, 44, 32), (55, 54, 39), (67, 65, 47), (91, 88, 63)],
         "navy_grey": [(39, 44, 46), (48, 54, 57), (57, 64, 68), (76, 86, 91)],
         "swat": [(21, 25, 35), (27, 33, 46), (35, 42, 58), (49, 58, 79)]}
BLACK = (29, 31, 33)
# Middle of the near knee in the pictures of idle, start, walk, stop_a and stop_b.
KNEES = [45] * 8 + [45, 46, 48, 52, 56] + [58, 57, 57, 53, 50, 47, 45, 44, 44, 42, 46, 47, 48, 54, 56, 55] + [56, 54, 50, 47] + [45, 45, 45, 45]
# And of its ankle.
ANKLES = [43] * 8 + [41, 37, 54, 52, 55] + [60, 58, 55, 51, 47, 42, 39, 35, 31, 25, 24, 25, 28, 36, 45, 55] + [50, 51, 47, 43] + [32, 32, 33, 38]
# How far the upper body goes down in them, as in ArmedLook._fits().
DOWN = [-2] * 8 + [-1, 0, -2, -2, -2] + [0, 0, -1, -2, -2, -2, -2, -1] * 2 + [0, -1, -2, -2] + [1, 0, -1, -2]
BELT, HIP, KNEE = 69, 51, 101  # rows and column
ENDS = 95  # the knee pads begin
# Hip pouch and holster with its straps, as they are drawn on the soldier who stands (art/soldier_james.png): where, how far
# from there to the pictures of clothes, and whether it goes along with the thigh.
GEARS = [((48, 67, 56, 80), False), ((48, 80, 66, 94), True)]
ASIDE = -11


def thigh(i, y):
    return HIP + (KNEES[i] - HIP) * (y - 72) / (KNEE - 72)


def far_leg(q, i, ramp):
    """A tone darker than the near one, so that they stay apart as they pass each other."""
    was = q.copy()
    for y in range(80 + DOWN[i], 126):
        top, bottom = ((72, HIP), (KNEE, KNEES[i])) if y < KNEE else ((KNEE, KNEES[i]), (124, ANKLES[i]))
        slope = (bottom[1] - top[1]) / (bottom[0] - top[0])
        near = top[1] + slope * (y - top[0])
        wide = (8 if y < 90 else 7) * (1 + slope * slope) ** .5
        for x in range(WIDE):
            if abs(x - near) > wide and was[y, x, 3]:
                for k in (1, 2, 3):
                    if (was[y, x, :3] == ramp[k]).all():
                        q[y, x, :3] = ramp[k - 1]
    return q


def gear():
    him = load(ART / "soldier_james.png")[:TALL, :128]
    c = him[..., :3].astype(int)
    cloth = (c[..., 0] - c[..., 2] > 9) & (abs(c[..., 0] - c[..., 1]) < 14)
    him[cloth] = 0
    return him


def steady(q, plain, i, ramp, folds, him):
    down = DOWN[i]
    pouch = him[67:80, 48:56]
    if (q[69 + down:82 + down, 48 + ASIDE:56 + ASIDE] == pouch)[pouch[..., 3] > 0].all():
        return q  # done before
    on = plain[..., 3] > 0
    ink = on & (plain[..., :3] == INK).all(-1)
    new = np.zeros((TALL, WIDE), bool)
    for y in range(BELT + down - 4, ENDS + min(down, 0)):
        to = WIDE if y < 80 + down else int(round(thigh(i, y))) + 7
        new[y, :to] = True
    tones = by_form(on & ~ink)
    for y in range(BELT + down - 9, BELT + down - 4):  # loose bits above the belt
        q[y] = 0
    for y in range(ENDS + down, ENDS + 5):  # what is left of the old holster above the knee
        back = np.nonzero(on[y])[0][0]
        q[y, :back - 1] = 0
        q[y, back - 1 if q[y, back - 1, 3] else back] = (*INK, 255)
    q[new] = 0
    cloth = new & on
    near_gear = nd.binary_dilation(folds == 254, np.ones((5, 5)))  # its folds belong to the old holster
    tones = np.where((folds < 4) & ~near_gear, np.minimum(folds, np.maximum(tones, 1)), np.maximum(tones, 1))
    q[cloth, :3] = np.array(ramp)[tones][cloth]
    q[cloth, 3] = 255
    q[cloth & ink, :3] = INK
    for y in range(BELT + down, BELT + down + 4):  # the belt
        row = np.nonzero(on[y])[0]
        if len(row):
            edge = y in (BELT + down, BELT + down + 3)
            q[y, row[0]:row[-1] + 1] = (*(INK if edge else BLACK), 255)
            if not edge:
                q[y, [row[0], row[-1]], :3] = INK
    for (x0, y0, x1, y1), with_thigh in GEARS:
        for y in range(y0, y1):
            by = int(round(thigh(i, y) - thigh(0, y))) if with_thigh else 0
            to = y + down + 2  # he stands as in picture 0
            for x in range(x0, x1):
                if him[y, x, 3] and (x < 57 or on[to, x + ASIDE + by]):  # the straps end where the leg does
                    q[to, x + ASIDE + by] = him[y, x]
    return far_leg(q, i, ramp)


def without_holster(q, arms, i):
    """The jacket had bits of the old holster beside the hand."""
    low = np.zeros((TALL, WIDE), bool)
    low[BELT + DOWN[i] + 3:] = True
    hand = nd.binary_dilation(arms[..., 3] > 0, np.ones((3, 3)))
    q[low & ~hand] = 0
    spots, many = nd.label(q[..., 3] > 0, np.ones((3, 3)))
    small = np.bincount(spots.ravel()) < 20
    q[small[spots] & low] = 0
    return q


def main():
    done, outlined = json.loads(DONE.read_text()), json.loads(OUTLINED.read_text())
    plain = cells(load(HERE / "hips.png"))
    folds = cells(np.repeat(np.array(Image.open(HERE / "folds.png"))[..., None], 4, -1))[..., 0]
    him = gear()
    arms = cells(load(CLOTHES / "torso.png"))
    for uniform, ramp in RAMPS.items():
        for name in (uniform, f"{uniform}_legs"):
            path = CLOTHES / f"{name}.png"
            sheet = load(path)
            pictures = cells(sheet).copy()
            for i in range(len(KNEES)):
                pictures[i] = without_holster(pictures[i], arms[i], i) if name == uniform else steady(pictures[i], plain[i], i, ramp, folds[i], him)
            Image.fromarray(sheet_of(pictures, *sheet.shape[:2])).save(path)
            done[name] = outlined[name] = "".join(mark(one) for one in pictures)
    for path, kept in ((DONE, done), (OUTLINED, outlined)):
        path.write_text(json.dumps(kept, indent="\t", sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
