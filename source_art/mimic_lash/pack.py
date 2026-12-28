"""Makes art/mimic_lash.png and art/lash.png: how the Mimic throws a tentacle out of its arm, and the tentacle.

    python3 source_art/mimic_lash/pack.py

The pictures of the Mimic are from PixelLab (/animate-pixminimax, out of open_10 of source_art/mimic_grab, 208 high, feet in row
201), and those in which it lifts are the ones of the grab. Where the tentacle comes out the hand is taken off.
ROOTS in scripts/lash.gd are the ends of the arms, as they are written here.

The tentacle is drawn by this script: one strip for each width, which repeats every LONG pixels, and a claw at its end, open and
shut. The game bends the strips, see scripts/lash.gd.
"""
import math
import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
GRAB = f"{HERE}/../mimic_grab"
SIZE, COLUMNS = 208, 4
# In the order of the sheet: the file, and where the arm ends once the hand is off.
PICTURES = [(f"{HERE}/draws", None), (f"{HERE}/back", None), (f"{HERE}/swings", None), (f"{HERE}/thrown", (172, 80)),
            (f"{GRAB}/lift_2", (130, 79)), (f"{GRAB}/high", (152, 53)), (f"{GRAB}/thrust", (159, 30)), (f"{GRAB}/open_10", None)]
HAND = 34
SPECK = 12

LONG = 96
WIDTHS = [18, 15, 12, 9, 7, 5]
HOOKS = 5  # pixels below the strip for the hooks
INK = [(8, 5, 8), (26, 10, 16), (52, 15, 22), (88, 24, 28), (134, 42, 42), (190, 88, 80)]
BONE = [(141, 134, 114), (216, 208, 180)]


def clean(picture):
    pixels = np.array(picture.crop((0, 0, SIZE, SIZE)))
    pixels[pixels[..., 3] < 128] = 0
    pixels[pixels[..., 3] > 0, 3] = 255
    parts, _ = ndimage.label(pixels[..., 3] > 0, np.ones((3, 3)))
    size = np.bincount(parts.ravel())
    pixels[(parts > 0) & (size[parts] < SPECK)] = 0
    return pixels


def body():
    sheet = Image.new("RGBA", (SIZE * COLUMNS, SIZE * -(-len(PICTURES) // COLUMNS)))
    rows, columns = np.mgrid[0:SIZE, 0:SIZE]
    for i, (name, root) in enumerate(PICTURES):
        pixels = clean(Image.open(f"{name}.png").convert("RGBA"))
        if root:  # everything beyond the wrist, along the way that the arm points
            elbow = np.array((root[0] - 26, root[1] + (0 if "thrown" in name else 18)))
            way = (np.array(root) - elbow) / np.linalg.norm(np.array(root) - elbow)
            ahead = (columns - root[0]) * way[0] + (rows - root[1]) * way[1]
            near = np.hypot(columns - root[0], rows - root[1]) < HAND
            pixels[near & (ahead > np.where(rows % 3 == 0, 2, -1))] = 0
        feet = np.where(pixels[..., 3].any(1))[0].max()
        pixels = np.roll(pixels, 201 - feet, 0)
        if root:
            print(os.path.basename(name), "ahead", root[0] - SIZE // 2 + 10, "up", 201 - root[1] - (201 - feet))
        sheet.paste(Image.fromarray(pixels), (i % COLUMNS * SIZE, i // COLUMNS * SIZE))
    sheet.save(f"{HERE}/../../art/mimic_lash.png")


def strip(wide):
    picture = np.zeros((wide + HOOKS, LONG, 4), np.uint8)
    for x in range(LONG):
        turn = x / LONG * math.tau
        for y in range(wide):
            v = (y + 0.5) / wide * 2.0 - 1.0  # -1 is the upper edge
            # Strands that wind round it, thin black gaps between them, and lit from above.
            strand = math.sin(turn * 6.0 + math.asin(max(-1.0, min(1.0, v))) * 2.2 + 0.7 * math.sin(turn * 2.0))
            light = 2.3 - 1.7 * abs(v + 0.25) + 1.1 * strand + 0.35 * math.sin(turn * 5.0 + v * 4.0)
            ink = int(max(1, min(4, round(light))))
            if abs(strand) < 0.16 and wide > 6:
                ink = 0
            if y == 0 or y == wide - 1:
                ink = 0
            elif wide > 6 and y == max(1, round(wide * 0.24)) and strand > 0.75:
                ink = 5
            picture[y, x] = (*INK[ink], 255)
        if wide > 6 and x % 24 in (4, 5, 6, 7):  # hooks, bent back to where it comes from
            step = x % 24 - 4
            for y in range(min(HOOKS, step + 1 + wide // 9)):
                picture[wide - 1 + y, (x - y) % LONG] = (*(BONE[1] if step == 3 else BONE[0]), 255)
    return picture


def claw(spread):
    big = 28
    picture = np.zeros((big, big, 4), np.uint8)
    for one in (-1.0, 0.15, 1.0):
        x, y, turn = 5.0, big / 2.0, one * spread
        steps = 38
        for step in range(steps):
            part = step / steps
            turn -= one * (0.034 if spread > 1.0 else 0.043)
            x += math.cos(turn) * 0.55
            y += math.sin(turn) * 0.55
            thick = 2.9 * (1.0 - part) + 0.6
            for dy in range(-4, 5):
                for dx in range(-4, 5):
                    far = math.hypot(dx, dy)
                    px, py = int(round(x)) + dx, int(round(y)) + dy
                    if far > thick or not (0 <= px < big and 0 <= py < big):
                        continue
                    edge = far > thick - 1.0 and dy > 0
                    ink = (BONE[0] if edge else BONE[1]) if part > 0.62 else (INK[1] if edge else (INK[4] if dy < 0 else INK[3]))
                    picture[py, px] = (*ink, 255)
    solid = picture[..., 3] > 0
    edge = ndimage.binary_dilation(solid) & ~solid
    picture[edge] = (*INK[0], 255)
    return picture


def tentacle():
    tall = sum(wide + HOOKS + 1 for wide in WIDTHS)
    sheet = np.zeros((tall, LONG + 60, 4), np.uint8)
    y = 0
    for wide in WIDTHS:
        one = strip(wide)
        sheet[y:y + one.shape[0], :LONG] = one
        print("strip", wide, "from row", y)
        y += wide + HOOKS + 1
    sheet[0:28, LONG + 1:LONG + 29] = claw(1.15)
    sheet[29:57, LONG + 1:LONG + 29] = claw(0.8)
    Image.fromarray(sheet).save(f"{HERE}/../../art/lash.png")


body()
tentacle()
