#!/usr/bin/env python3
"""The chest and arms of a drawn uniform (navy_olive, navy_grey, swat) for whoever holds a gun: art/clothes/*_armed.png.

    python3 source_art/navy_uniform/armed_chest.py

Until 27 Dec that chest came from picture 160, which is turned away: half of it was the pack, and the vest was a strip in front
(the designer: "the new versions seem to cover the vest a bit more and show more of the backpack, like the perspective is a bit
off"). Now it is the chest of the standing picture, with the vest towards us, and the arm is the drawn one too, with its
folds, patch and elbow pad. Run it last, after outline.py, shading.py and holster.py. No generations.
See ArmedLook._ready_arm() for where everything lies, and Arms.starts for the shoulder, which is further back than usual.
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as nd

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from outline import CLOTHES, TALL, WIDE, cells, load
from holster import RAMPS

INK = (18, 21, 26, 255)
SIGN = (196, 201, 206)
DARK, MIDDLE, LIGHT = (29, 31, 33, 255), (37, 38, 42, 255), (50, 50, 50, 255)
MOVED = (5, 2)  # from the standing picture to where ArmedLook expects the chest
# What the arm had hidden: the side of the pack, its strap, the side of the vest with its pouches. From column 27, row 34.
BEHIND = [
    "kkkkkkkkkkkkkkkkkkkk",
    "kkddddkkddkkkkkddkkk",
    "kdddddkkdmdkkkkdddkk",
    "kddmddkkdmdkkkkkddkk",
    "kddddddkddmdkkkkkkkk",
    "kddddddkkdmdkkkddddk",
    "kddmmddkkddmdkkdmmdk",
    "kkkkkkkkkkdmdkkkkkkk",
    "kddddddkkkddmdkddddk",
    "kdmmmddkkkkdmdkdmmdk",
    "kddddddkkkkddmkddddk",
    "kkkkkkkkkkkkddkkkkkk",
    "kddddddkkddkkkkddddk",
    "kdmlmddkddmdkkkdmmdk",
    "kddddddkddmdkkkdmmdk",
    "kdmmmddkddmdkkkddddk",
    "kddddddkddddkkkkkkkk",
    "kdmlmddkkkkkkkddkddk",
    "kddddddkddddkdmdkmdk",
    "kdmmmddkdmmdkdmdkmdk",
    "kddddddkdmmdkdmdkmdk",
    "kkddddkkddddkdddkddk",
    "kkkkkkkkkkkkkkkkkkkk",
    "..kkkkkkdddkkddkkddk",
    "......kkkkkkkkkkkkkk"]
AT = (27, 33)
INKS = {"k": INK, "d": DARK, "m": MIDDLE, "l": LIGHT}


def middle(y):
    """The middle column of the hanging arm."""
    return 38 - 3 * (y - 42) / 18 if y < 60 else 35 + 4 * (y - 60) / 16


def limb(q, top, bottom, joint, size):
    """The part of the arm between two rows, turned so that it points ahead. `joint`: the row that it turns on, and where that
    is in the piece."""
    row, (at, across) = joint
    made = np.zeros((size[1], size[0], 4), np.uint8)
    for x in range(size[0]):
        y = row + x - at
        if top <= y <= bottom:
            for k in range(size[1]):
                made[k, x] = q[y, int(round(middle(y))) + across - k]
    return made


def rounded(on, ends):
    """No corners at its ends."""
    for x, cut in ends:
        rows = np.nonzero(on[:, x, 3])[0]
        if len(rows):
            on[rows[:cut], x] = 0
            on[rows[len(rows) - cut:], x] = 0


def lined(piece):
    full = np.pad(piece[..., 3] > 0, 1)
    rim = (full & ~nd.binary_erosion(full))[1:-1, 1:-1]
    piece[rim] = INK
    return piece


def made(name):
    top = cells(load(CLOTHES / f"{name}.png"))[0].copy()
    ramp = np.array(RAMPS[name])
    old = load(CLOTHES / f"{name}_armed.png")
    y, x = np.mgrid[0:TALL, 0:WIDE]
    # The arm: from the shoulder to the end of the glove, between the pack and the vest.
    c = top[..., :3].astype(int)
    gear = (c.max(-1) - c.min(-1) < 6) | (top[..., :3] == INK[:3]).all(-1)
    half = np.interp(y, [34, 38, 42, 52, 56, 60, 75], [5, 7, 7, 7, 6, 6, 5])
    mid = np.vectorize(middle)(y)
    arm = (top[..., 3] > 0) & (y >= 34) & (y <= 80) & (abs(x - mid) <= half + 1) & (~gear | (y > 54) & (abs(x - mid) <= half - 1))
    spots, _ = nd.label(arm, np.ones((3, 3)))
    arm = nd.binary_fill_holes(spots == np.bincount(spots[arm]).argmax())
    drawn = np.where(arm[..., None], top, 0)
    # The chest without either arm.
    chest = top.copy()
    chest[(y > 66) & (x < 45) | (x > 60) & (y > 65) | (x > 64) & (y > 61) | (y > 71)] = 0
    chest[nd.binary_dilation(arm) & (x < 47)] = 0
    for k, line in enumerate(BEHIND):
        for j, ink in enumerate(line):
            here = AT[1] + k, AT[0] + j
            if ink != "." and (chest[here][3] == 0):
                chest[here] = INKS[ink]
    chest[(y > 56) & (x < 33)] = 0
    for k, cut in ((33, 4), (34, 2), (35, 1), (36, 1), (55, 1), (56, 2)):  # the pack is round
        first = np.nonzero(chest[k, :, 3])[0]
        first = first[first >= 27][:cut]
        chest[k, first] = 0
        chest[k, first[-1] + 1] = INK
    ys, xs = np.nonzero((chest[..., :3] == SIGN).all(-1) & (chest[..., 3] > 0))
    if len(ys):  # POLICE goes ahead as far as the vest does, or the arm covers half of it
        box = np.s_[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        sign = chest[box].copy()
        chest[box] = DARK
        end = min(np.nonzero(chest[y, :, 3])[0].max() for y in range(ys.min(), ys.max() + 1))
        chest[ys.min():ys.max() + 1, end - sign.shape[1]:end] = sign
        print(name, "label from", xs.min(), "to", end - sign.shape[1], "wide", sign.shape[1])
    body = np.zeros_like(chest)
    body[MOVED[1]:, MOVED[0]:] = chest[:-MOVED[1], :-MOVED[0]]
    out = np.zeros((TALL, 2 * WIDE, 4), np.uint8)
    out[:, :WIDE] = body
    upper = limb(drawn, 34, 63, (42, (7, 8)), (31, 16))
    rounded(upper, ((0, 3), (1, 2), (28, 3), (27, 2)))
    fore = limb(drawn, 57, 77, (60, (6, 7)), (28, 14))
    whole = 6 + 11  # from there on the drawn wrist gets thin, but the hand of Arms needs a sleeve and a cuff to sit on
    for x in range(whole + 1, 28 - 3):
        fore[:, x] = fore[:, whole]
        if x >= 22:
            on = fore[:, x, 3] > 0
            fore[on, x] = MIDDLE if x == 23 else DARK
    fore[:, 25:] = 0
    out[:16, WIDE:WIDE + 31] = lined(upper)
    out[20:34, WIDE:WIDE + 28] = lined(fore)
    out[40, WIDE:WIDE + 3] = old[40, WIDE:WIDE + 3]  # the glove
    return out


def main():
    for name in RAMPS:
        Image.fromarray(made(name)).save(CLOTHES / f"{name}_armed.png")


if __name__ == "__main__":
    main()
