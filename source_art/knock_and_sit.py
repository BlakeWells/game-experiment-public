"""Adds two movements to every sheet in art/clothes, behind the five pictures of "cringe" in the 16th row:

    knock  185, 186       the fist up in front of the face, and against the door
    sit    187, 188, 189  on the floor with the knees up: breathing in, breathing out, and with the head hanging

    python3 source_art/knock_and_sit.py [game folder]

Nothing is generated: arms, legs and heads come from other pictures and are put together the same way on every sheet,
so whatever is worn fits. It only writes its own pictures and can run as often as needed. Run it after cringe.py, which
empties the rest of that row, and before builds.py.
"""
import os
import sys

from PIL import Image

from cringe import BELOW, COLUMNS, H, HEAD, W, cell, lean

FIRST = 185
# Knocking: legs and raised fist from one picture, the arm held out from another, moved so that the hips meet.
FIST, HITS = 101, 161
HITS_BY = (-3, 1)
# Sitting: the legs of climbing, turned about the hips, and the upper body of standing, with a hand on the floor.
CLIMBS, TURN, ABOUT, DOWN = 174, 49, (32, 72), (4, 56)
STANDS = 0
# How far the upper body moves and leans, and the head on top of that.
POSES = [((-8, 57), -0.04, (0, 0)), ((-8, 58), -0.02, (0, 0)), ((-8, 59), 0.1, (2, 3))]
# The other arm, from the elbow down: it is behind the knee.
FAR_ARM = (61, 48, W, H)
GREAT = 8


def turned(picture, angle, about, by):
    """Turned without soft edges: eight times as large, and then the middle of every pixel."""
    large = picture.resize((W * GREAT, H * GREAT), Image.NEAREST)
    large = large.rotate(angle, Image.NEAREST, center=(about[0] * GREAT, about[1] * GREAT), translate=(by[0] * GREAT, by[1] * GREAT))
    return large.resize((W, H), Image.NEAREST)


def put(sheet, number, picture):
    sheet.paste(picture, (number % COLUMNS * W, number // COLUMNS * H))


def main(game):
    folder = os.path.join(game, "art/clothes")
    for file in sorted(os.listdir(folder)):
        name = file[:-4].removeprefix("w_")
        if not file.endswith(".png") or file.startswith(("icon_", "floor_", "old_head", "heavy_head")):
            continue
        sheet = Image.open(f"{folder}/{file}").convert("RGBA")
        below = name in BELOW
        put(sheet, FIRST, cell(sheet, FIST))
        put(sheet, FIRST + 1, cell(sheet, FIST) if below else lean(cell(sheet, HITS), HITS_BY, 0.0))
        for i, (by, slant, bows) in enumerate(POSES):
            if below:
                picture = turned(cell(sheet, CLIMBS), TURN, ABOUT, DOWN)
            else:
                picture = cell(sheet, STANDS)
                picture.paste((0, 0, 0, 0), FAR_ARM)
                more = bows if name in HEAD else (0, 0)
                picture = lean(picture, (by[0] + more[0], by[1] + more[1]), slant)
            put(sheet, FIRST + 2 + i, picture)
        sheet.save(f"{folder}/{file}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
