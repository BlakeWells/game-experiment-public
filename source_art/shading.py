#!/usr/bin/env python3
"""Gives all clothes, heads and lying bodies the tones of the soldiers, so everybody looks drawn by one hand (the designer, 27 Dec).

    python3 source_art/shading.py [names of sheets]

Run it after outline.py, which draws the lines that it goes by. No generations. Where Rynn's uniform (navy_olive) shows cloth in
the same picture, its folds are taken over; elsewhere every part between two black lines is round and lit from above and in
front. Colours get a little duller, like those of the soldiers. It remembers in shaded.json what it has done, and tells
outline.py, so both can run as often as you like.
"""
import json
import sys

import numpy as np
from scipy import ndimage as nd
from PIL import Image

from outline import BODIES, CLOTHES, ART, DONE as OUTLINED, INK, LEAVE, LIGHT, TALL, WIDE, cells, load, mark, sheet_of

DONE = OUTLINED.with_name("shaded.json")
# What has the soldiers' tones already, or is no cloth.
HARD = LEAVE + ("gas_mask", "face_mask", "flashlight", "tool_belt")
HEADS = ("head", "neck", "hair_", "old_head", "heavy_head")
CLOTH = np.array([(43, 44, 32), (55, 54, 39), (67, 65, 47), (91, 88, 63)])  # Rynn's, from dark to lit
TONES = np.array([.52, .66, .82, 1.])
SKIN = np.array([.80, .86, .93, 1.])
FOLD = 7  # pixels, at least
DULL, DIM = .16, .90
SIGN = (208, 212, 214)  # POLICE on the vest stays as it is, or it would flicker


def soldiers_tones(count):
    """For every picture which of the four tones his cloth has there, -1 where he shows none."""
    tones = np.full((count, TALL, WIDE), -1)
    for name in ("navy_olive_legs", "navy_olive"):
        a = cells(load(CLOTHES / f"{name}.png"))[:count].astype(int)
        far = np.abs(a[..., None, :3] - CLOTH).sum(-1)
        on = a[..., 3] > 0
        tones[on] = np.where(far.min(-1) < 14, far.argmin(-1), -1)[on]
    for one in tones:  # folds, but no loose dots: those would flicker
        spots, many = nd.label((one >= 0) & (one < 3), np.ones((3, 3)))
        if many:
            small = np.bincount(spots.ravel()) < FOLD
            small[0] = False
            one[small[spots]] = 3
    return tones


def by_form(body):
    tones = np.full(body.shape, 3)
    parts, _ = nd.label(body)
    for k, box in enumerate(nd.find_objects(parts), 1):
        part = np.pad(parts[box] == k, 9)
        if part.sum() < 25:
            continue
        down, right = np.gradient(nd.gaussian_filter(part.astype(float), 2.6))
        lit = down - .75 * right
        deep = nd.distance_transform_edt(part)
        t = np.full(part.shape, 3)
        t[lit < -.045] = 2
        t[(lit < -.095) & (deep < 3.2)] = 1
        t[(lit < -.13) & (deep < 1.6)] = 0
        tones[box][part[9:-9, 9:-9]] = t[part]
    return tones


def shade(a, his=None, skip=None):
    """One picture with its tones."""
    colour = a[..., :3].astype(float)
    on = a[..., 3] > 127
    body = on & (a[..., :3] != INK).any(-1) & (a[..., :3] != SIGN).any(-1)
    if skip is not None:
        body &= ~skip
    skin = body & (colour[..., 0] - colour[..., 2] > 35) & (colour @ LIGHT > 120)
    tones = by_form(body)
    if his is not None:
        tones = np.where((his >= 0) & ~skin, np.minimum(his, np.maximum(tones, 1)), tones)
    new = colour * TONES[tones][..., None]
    grey = (new @ LIGHT)[..., None]
    new = np.where(skin[..., None], colour * SKIN[tones][..., None], (new * (1 - DULL) + grey * DULL) * DIM)
    out = a.copy()
    out[body, :3] = new[body].round().clip(0, 255)
    return out, skin


def clothes(names, done, outlined):
    his = None
    bare = {}
    paths = sorted(CLOTHES.glob("*.png"), key=lambda path: (path.stem.removeprefix("w_") != "torso", path.stem))
    for path in paths:
        name = path.stem
        plain = name.removeprefix("w_")
        of = "w_" if name.startswith("w_") else ""
        if plain.startswith(HARD):
            continue
        sheet = load(path)
        high, wide = sheet.shape[:2]
        if wide != 12 * WIDE or high % TALL:
            continue
        pictures = cells(sheet)
        known = done.get(name, "")
        todo = [] if names and name not in names else [i for i in range(len(pictures)) if pictures[i, ..., 3].any() and known[i * 8:i * 8 + 8] != mark(pictures[i])]
        if todo:
            if his is None:
                his = soldiers_tones(len(pictures))
            pictures = pictures.copy()
            for i in todo:
                pictures[i], skin = shade(pictures[i], None if plain.startswith(HEADS) else his[i])
                if plain != "torso": # a bare arm is the same below every sleeve: ArmedLook compares them
                    under = bare[of][i]
                    same = skin & (under[..., 3] > 127) & (under[..., 0].astype(int) - under[..., 2] > 35) & (under[..., :3] @ LIGHT > 96)
                    pictures[i][same] = under[same]
            Image.fromarray(sheet_of(pictures, high, wide)).save(path)
            print(f"{name}: {len(todo)} pictures")
        if plain == "torso":
            bare[of] = pictures
        if todo:
            done[name] = "".join(mark(one) for one in pictures)
            outlined[name] = done[name]


def bodies(names, done, outlined):
    for name in BODIES:
        path = ART / f"{name}.png"
        if names and name not in names or not path.exists():
            continue
        picture = load(path)
        if done.get(name) == mark(picture):
            continue
        red, green, blue = (picture[..., i].astype(int) for i in range(3))
        wet = (red > 1.8 * green) & (red > 1.6 * blue) & (red < 170)
        if name.startswith("dead_convert_"):  # what grew out of them is left alone, as in the living ones
            wet |= (red - blue > 35) & (picture[..., :3] @ LIGHT > 120)
        Image.fromarray(shade(picture, None, wet)[0]).save(path)
        done[name] = outlined[name] = mark(load(path))
        print(name)


def main():
    done = json.loads(DONE.read_text()) if DONE.exists() else {}
    outlined = json.loads(OUTLINED.read_text())
    clothes(sys.argv[1:], done, outlined)
    bodies(sys.argv[1:], done, outlined)
    for path, kept in ((DONE, done), (OUTLINED, outlined)):
        path.write_text(json.dumps(kept, indent="\t", sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
