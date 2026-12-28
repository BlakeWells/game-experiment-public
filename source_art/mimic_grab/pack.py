"""Makes art/mimic_grab.png: how the Mimic takes somebody by the throat, lifts them and lets them fall.

    python3 source_art/mimic_grab/pack.py

The pictures are from PixelLab (/animate-pixminimax, out of the picture in which it holds on, 208 x 208, feet in row 201).
Its fist was closed around something black there. That is taken out, so the neck of whoever it holds shows between the fingers.
Prints where the grip is in each picture, for GRIPS in scripts/grab.gd.
"""
import os

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
SIZE, COLUMNS = 208, 6
# In the order of the sheet, with the middle of the fist where it is closed.
PICTURES = [("open_06", None), ("open_05", None), ("open_04", None), ("open_03", None), ("open_02", None),
            ("hold", (144, 91)), ("lift_1", (145, 84)), ("lift_2", (145, 67)), ("high", (161, 41)), ("thrust", (170, 21)),
            ("open_08", None), ("open_10", None)]
NEAR, BLACK, SPECK = 17, 34, 12


def clean(picture):
    pixels = np.array(picture)
    pixels[pixels[..., 3] < 128] = 0
    pixels[pixels[..., 3] > 0, 3] = 255
    parts, _ = ndimage.label(pixels[..., 3] > 0, np.ones((3, 3)))
    size = np.bincount(parts.ravel())
    pixels[(parts > 0) & (size[parts] < SPECK)] = 0
    return pixels


sheet = Image.new("RGBA", (SIZE * COLUMNS, SIZE * -(-len(PICTURES) // COLUMNS)))
rows, columns = np.mgrid[0:SIZE, 0:SIZE]
for i, (name, fist) in enumerate(PICTURES):
    pixels = clean(Image.open(f"{HERE}/{name}.png").convert("RGBA"))
    if fist:
        inside = np.hypot(columns - fist[0], rows - fist[1]) < NEAR
        pixels[inside & (pixels[..., :3].max(2) < BLACK)] = 0
        left = inside & (pixels[..., 3] > 0) & (columns > fist[0] - 10)
        print(name, "grip", columns[left].mean().round(), rows[left].mean().round())
    feet = np.where(pixels[..., 3].any(1))[0].max()
    print(name, "feet", feet)
    pixels = np.roll(pixels, 201 - feet, 0)
    sheet.paste(Image.fromarray(pixels), (i % COLUMNS * SIZE, i // COLUMNS * SIZE))
sheet.save(f"{HERE}/../../art/mimic_grab.png")
