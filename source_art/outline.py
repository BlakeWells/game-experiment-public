#!/usr/bin/env python3
"""Draws the black line around every piece of clothing, in all its pictures, like that of the soldiers (the designer's choice).

    python3 source_art/outline.py [names of sheets]

Run it last, after new poses or new or redrawn sheets. It remembers in outlined.json what it has drawn, so pictures that
have their line are left alone and only new or changed ones get one. Uniforms (navy_..., swat) and the soldiers themselves are
drawn with lines inside, and only get the black one around the whole figure. Then run shading.py.
"""
import hashlib
import json
import pathlib
import sys

import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
ART = HERE.parent / "art"
CLOTHES = ART / "clothes"
DONE = HERE / "outlined.json"
INK = np.array([18, 21, 26.0])
WIDE, TALL = 100, 140
SIDES = ((1, 0), (-1, 0), (0, 1), (0, -1))
LIGHT = [0.3, 0.59, 0.11]
SKIN = ("head", "torso", "neck", "old_head", "heavy_head")
# Things on the floor and in the bag, masks that only say where something shows, wounds, hair on a face, the axe, uniforms, the officers' gear.
LEAVE = ("floor_", "icon_", "under_", "claws_", "open_", "beard_", "axe_swing", "navy_", "swat", "look_", "duffel", "police_", "detective_")
# Whole figures in one style, and the pieces of a uniform, from the lowest to the one on top.
SOLDIERS = ("soldier_james", "soldier_james_night", "soldier_conner", "soldier_conner_night", "soldier_pilot")
UNIFORMS = ("navy_olive", "navy_grey", "swat")
PIECES = ("_legs", "_boots", "", "_mask", "_helmet", "_collar")
# Bodies with a picture of their own, lying in their blood.
BODIES = ["corpse", "corpse_ellen", "dead_james_bare", "dead_conner_bare", "dead_pilot_bare"] + \
    sorted(path.stem for path in ART.glob("dead_convert_*.png") if path.stem != "dead_convert_plant")


def load(path):
    return np.array(Image.open(path).convert("RGBA"))


def cells(sheet):
    high, wide = sheet.shape[:2]
    return sheet.reshape(high // TALL, TALL, wide // WIDE, WIDE, 4).transpose(0, 2, 1, 3, 4).reshape(-1, TALL, WIDE, 4)


def sheet_of(pictures, high, wide):
    return pictures.reshape(high // TALL, wide // WIDE, TALL, WIDE, 4).transpose(0, 2, 1, 3, 4).reshape(high, wide, 4)


def moved(what, down, right):
    """The same, so many pixels further on, with nothing where it came from."""
    new = np.zeros_like(what)
    high, wide = what.shape[1:3]
    new[:, max(down, 0):high + min(down, 0), max(right, 0):wide + min(right, 0)] = \
        what[:, max(-down, 0):high + min(-down, 0), max(-right, 0):wide + min(-right, 0)]
    return new


def edge(drawn, goes_on):
    """What of it lies beside something that is neither it nor what it goes on in."""
    found = np.zeros_like(drawn)
    for side in SIDES:
        found |= drawn & ~moved(goes_on, *side)
    return found


def outline(name, before, shapes):
    """The pictures of one sheet with their line."""
    plain = name.removeprefix("w_")
    of = "w_" if name.startswith("w_") else ""
    colour = before[..., :3].astype(float)
    drawn = before[..., 3] > 127
    light = colour @ LIGHT

    def with_skin(*others):
        whole = drawn.copy()
        for other in others:
            if other in shapes and shapes[other].shape == whole.shape:
                whole |= shapes[other]
        return whole

    if plain in SKIN: # one skin: no line between head, neck and chest
        line = edge(drawn, with_skin(of + "head", of + "torso", of + "neck"))
        folds = np.zeros_like(drawn)
    else:
        bare = (colour[..., 0] - colour[..., 2] > 35) & (light > 120)
        line = np.where(bare, edge(drawn, with_skin(of + "head", of + "neck")), edge(drawn, drawn))
        # Seams and folds that are there already, thin and darker than both sides, get deeper.
        folds = np.zeros_like(drawn)
        for one, other in (SIDES[:2], SIDES[2:]):
            beside = moved(drawn, *one) & moved(drawn, *other)
            folds |= drawn & beside & (np.minimum(moved(light, *one), moved(light, *other)) - light > 5)
    colour[folds] = colour[folds] * 0.5 + INK * 0.5
    colour[line] = INK
    after = before.copy()
    after[..., :3] = colour.round()
    after[~drawn] = before[~drawn]
    return after


def mark(picture):
    return hashlib.md5(np.where(picture[..., 3:] > 0, picture, 0).tobytes()).hexdigest()[:8]


def clothes(names, done):
    shapes = {}
    for name in ("head", "torso", "neck", "w_head", "w_torso", "w_neck"):
        shapes[name] = cells(load(CLOTHES / f"{name}.png"))[..., 3] > 127
    for path in sorted(CLOTHES.glob("*.png")):
        name = path.stem
        if name.removeprefix("w_").startswith(LEAVE) or (names and name not in names):
            continue
        sheet = load(path)
        high, wide = sheet.shape[:2]
        if wide != 12 * WIDE or high % TALL:
            continue
        before = cells(sheet)
        known = done.get(name, "")
        new = np.array([known[i * 8:i * 8 + 8] != mark(before[i]) for i in range(len(before))])
        if not new.any():
            continue
        after = np.where(new[:, None, None, None], outline(name, before, shapes), before)
        Image.fromarray(sheet_of(after, high, wide)).save(path)
        done[name] = "".join(mark(one) for one in after)
        print(f"{name}: {new.sum()} pictures")


def bodies(names, done):
    for name in BODIES:
        path = ART / f"{name}.png"
        if names and name not in names or not path.exists():
            continue
        picture = load(path)[None]
        if done.get(name) == mark(picture[0]):
            continue
        red, green, blue = (picture[..., i].astype(int) for i in range(3))
        # The pool: dark red below the body and joined to its lowest row, not the wounds on it.
        blood = (picture[..., 3] > 127) & (red < 95) & (red > 1.8 * green) & (red > 1.6 * blue)
        pool = np.zeros_like(blood)
        pool[:, -1] = blood[:, -1]
        for _ in range(sum(picture.shape[1:3])):
            grown = pool.copy()
            for side in SIDES:
                grown |= moved(pool, *side)
            grown &= blood
            if (grown == pool).all():
                break
            pool = grown
        body = (picture[..., 3] > 127) & ~pool
        line = edge(body, body)
        if name.startswith("dead_convert_"): # what grew out of them is too thin for a line, and has none in the living ones
            line &= ~((red - blue > 35) & (picture[..., :3] @ LIGHT > 120)) & ~blood & (red < 1.6 * green + 30)
        picture[line, :3] = INK
        Image.fromarray(picture[0]).save(path)
        done[name] = mark(picture[0])
        print(name)


def soldiers(names):
    """The soldiers' own sheets have a frame of nothing around every picture, so they can be done as a whole."""
    for name in SOLDIERS:
        if names and name not in names:
            continue
        path = ART / f"{name}.png"
        picture = load(path)
        drawn = picture[None, ..., 3] > 127
        line = edge(drawn, drawn)[0]
        if (picture[line, :3] != INK).any():
            picture[line, :3] = INK
            Image.fromarray(picture).save(path)
            print(name)


def uniforms(names):
    """The line goes around all pieces together, on whichever of them is on top there."""
    for name in UNIFORMS:
        if names and name not in names:
            continue
        pieces = {piece: load(CLOTHES / f"{name}{piece}.png") for piece in PIECES}
        high, wide = pieces[""].shape[:2]
        drawn = {piece: cells(sheet)[..., 3] > 127 for piece, sheet in pieces.items()}
        under = cells(load(CLOTHES / "head_covered.png"))[..., 3] > 127
        whole = np.any(list(drawn.values()), 0) | under
        line = edge(whole, whole)
        for piece in reversed(PIECES):
            mine = line & drawn[piece]
            line &= ~mine
            pictures = cells(pieces[piece]).copy()
            if (pictures[mine][:, :3] != INK).any():
                pictures[mine, :3] = INK
                Image.fromarray(sheet_of(pictures, high, wide)).save(CLOTHES / f"{name}{piece}.png")
                print(name + piece)


def main():
    done = json.loads(DONE.read_text()) if DONE.exists() else {}
    clothes(sys.argv[1:], done)
    bodies(sys.argv[1:], done)
    soldiers(sys.argv[1:])
    uniforms(sys.argv[1:])
    DONE.write_text(json.dumps(done, indent="\t", sort_keys=True) + "\n")


if __name__ == "__main__":
    main()
