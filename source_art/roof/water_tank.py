"""Draws art/water_tank.png: the wooden tank on the roof after years of weather.

Run from the project folder: python3 source_art/roof/water_tank.py
Same size and outline as the first, clean tank, so taps, ladder and saved maps still fit.
"""
import random
from PIL import Image

W, H = 126, 150
CLEAR = (0, 0, 0, 0)


def c(code):
    return tuple(int(code[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


# Few colours, muted, close to the rest of the roof.
WOOD, WOOD_WARM, WOOD_GREY, WOOD_PALE = c("795e4e"), c("80604c"), c("786658"), c("847467")
WOOD_WET, SEAM, GAP = c("5f4b40"), c("5b4638"), c("33291f")
IRON, IRON_LIGHT = c("2d3137"), c("3d434b")
SLATE, SLATE_LIGHT, SLATE_EDGE = c("2d3137"), c("363b43"), c("23262b")
STEEL, STEEL_DARK, STEEL_DEEP = c("727981"), c("5d636b"), c("4b5058")
RUST, RUST_DARK, RUST_PALE = c("7a4b35"), c("573b2f"), c("8d6044")
MOSS, MOSS_DARK, LIME = c("56603f"), c("434b35"), c("8f867a")

rng = random.Random(26)
im = Image.new("RGBA", (W, H), CLEAR)
px = im.load()


def dot(x, y, col, only=None):
    """Only paints over what is there already in one of these colours."""
    if 0 <= x < W and 0 <= y < H and (only is None or px[x, y] in only):
        px[x, y] = col


def box(x0, y0, x1, y1, col, only=None):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dot(x, y, col, only)


def line(x0, y0, x1, y1, col):
    steps = max(abs(x1 - x0), abs(y1 - y0))
    for i in range(steps + 1):
        x, y = round(x0 + (x1 - x0) * i / steps), round(y0 + (y1 - y0) * i / steps)
        box(x, y, x, y + 1, col)


# --- legs and braces -------------------------------------------------------
line(44, 101, 112, 140, IRON)
line(82, 101, 14, 140, IRON)
for x in (10, 40, 82, 112):
    box(x, 98, x + 4, 149, IRON)
    box(x, 98, x, 149, IRON_LIGHT)
    # Rust climbs up from the wet roof, unevenly.
    for i in range(5):
        top = rng.randint(3, 8)
        box(x + i, 149 - top, x + i, 149, RUST_DARK)
        box(x + i, 149 - top // 3, x + i, 149, RUST)
    box(x + 1, 101, x + 2, 102, RUST) # bolt
    box(x + 2, 103, x + 2, 103 + rng.randint(3, 9), RUST_DARK)
for x, y in ((61, 111), (62, 112), (63, 112), (64, 111), (30, 131), (31, 131), (96, 131), (97, 131)):
    dot(x, y, RUST_DARK, (IRON,))

# --- staves ----------------------------------------------------------------
STAVES = [(8, 17), (19, 27), (29, 37), (39, 47), (49, 57), (59, 67), (69, 77), (79, 87), (89, 97), (99, 107), (109, 117)]
TONES = [WOOD_GREY, WOOD, WOOD_WARM, WOOD, WOOD_GREY, WOOD, WOOD, WOOD_WARM, WOOD, WOOD_GREY, WOOD]
WOODS = (WOOD, WOOD_WARM, WOOD_GREY)
box(8, 16, 117, 91, SEAM)
for (a, b), tone in zip(STAVES, TONES):
    box(a, 16, b, 91, tone)
    for x in range(a, b + 1):
        # Sun and rain take the colour out below the eaves, damp darkens the foot.
        if rng.random() < 0.35:
            box(x, 18, x, 18 + rng.randint(1, 7), WOOD_PALE)
        box(x, 91 - rng.randint(1, 6), x, 91, WOOD_WET)
    for _ in range(2): # grain that has opened up
        x, y = rng.randint(a + 1, b - 1), rng.randint(32, 76)
        box(x, y, x, y + rng.randint(4, 10), SEAM, WOODS)
box(8, 16, 117, 17, WOOD_WET) # shade of the roof

# Splits.
for x, y, long in ((33, 33, 13), (74, 60, 13)):
    box(x, y, x, y + long, GAP)
    box(x + 1, y + 3, x + 1, y + long - 5, WOOD_PALE)

# It leaks at one seam: a dark wet run with lime along its edge.
for y in range(57, 92):
    half = 1 + (y - 57) // 13
    for x in range(68 - half, 69 + half):
        dot(x, y, WOOD_WET, WOODS + (WOOD_PALE,))
    if y % 13 < 9:
        dot(68 + half, y, LIME, WOODS + (WOOD_PALE, WOOD_WET))
box(68, 57, 68, 91, GAP)

# A plank somebody nailed over a bad place.
box(20, 60, 36, 66, WOOD_PALE)
box(20, 66, 36, 66, SEAM)
box(24, 63, 31, 63, WOOD_GREY)
for x in (21, 35):
    dot(x, 62, IRON)
    box(x, 63, x, 65, RUST)

# --- hoops, with rust running down from them ---------------------------------
ALL_WOOD = WOODS + (WOOD_PALE, WOOD_WET, SEAM)
for y in (28, 54, 80):
    box(8, y, 117, y + 1, IRON)
    x = 9
    while x < 117:
        wide = rng.randint(2, 7)
        box(x, y, min(x + wide, 117), y, RUST_DARK)
        if rng.random() < 0.6:
            box(x + 1, y + 1, min(x + wide - 1, 117), y + 1, RUST)
        if rng.random() < 0.6:
            down = rng.randint(3, 11)
            box(x + 1, y + 2, x + 1, y + 2 + down, RUST_DARK, ALL_WOOD)
            box(x + 1, y + 2, x + 1, y + 2 + down // 3, RUST, (RUST_DARK,))
        x += wide + rng.randint(7, 15)
    box(44, y - 1, 47, y + 2, IRON_LIGHT) # the lock of the hoop
    box(44, y + 2, 47, y + 2, RUST_DARK)

# --- roof ------------------------------------------------------------------
for y in range(1, 16):
    half = round((y - 1) * 3.86) + 2
    a, b = max(9, 63 - half), min(116, 62 + half)
    box(a, y, b, y, SLATE)
box(62, 0, 63, 0, STEEL_DEEP)
for row, y in enumerate((4, 7, 10, 13)): # rows of shingles
    half = round((y - 1) * 3.86)
    for x in range(63 - half, 62 + half):
        if (x + row * 4) % 9 < 7:
            dot(x, y, SLATE_LIGHT, (SLATE,))
        else:
            box(x, y, x, y + 1, SLATE_EDGE, (SLATE,))
box(9, 15, 116, 15, SLATE_EDGE)
for x, y, wide in ((41, 10, 5), (88, 11, 5)): # shingles gone, bare boards
    box(x, y, x + wide, y + 1, RUST_DARK)
    box(x, y, x + wide, y, SLATE_EDGE)
for x in range(18, 43): # moss on the side without sun
    if rng.random() < 0.6:
        box(x, 15 - rng.randint(0, 2), x, 15, MOSS_DARK, (SLATE, SLATE_LIGHT, SLATE_EDGE))
    if rng.random() < 0.3:
        dot(x, 15, MOSS, (MOSS_DARK,))
for x, y in ((60, 2), (61, 3), (61, 4), (66, 3), (66, 4), (66, 5)): # birds
    dot(x, y, LIME)

# --- platform ----------------------------------------------------------------
box(4, 92, 121, 97, STEEL_DARK)
box(4, 92, 121, 92, STEEL)
box(4, 97, 121, 97, STEEL_DEEP)
for x, wide in ((9, 7), (49, 8), (86, 4), (112, 7)): # paint has come off
    box(x, 94, x + wide, 96, RUST_DARK)
    box(x + 1, 95, x + wide - 1, 97, RUST)
    dot(x + wide // 2, 94, RUST_PALE)
for x in range(60, 78):
    box(x, 92, x, 92 + (x % 3 == 0) + (x % 7 == 0), MOSS_DARK if x % 4 else MOSS) # under the leak
for x, down in ((52, 3), (69, 4)):
    box(x, 98, x, 97 + down, RUST_DARK)

# --- ladder ------------------------------------------------------------------
for y in range(22, 148, 10):
    box(97, y, 105, y + 1, STEEL)
    box(97, y + 1, 105, y + 1, STEEL_DARK)
for x in (94, 106):
    box(x, 18, x + 2, 149, STEEL)
    box(x + 2, 18, x + 2, 149, STEEL_DARK)
for y in range(22, 148, 10): # rust sits where the rungs are welded on
    for x, way in ((96, 1), (106, -1)):
        if rng.random() < 0.4:
            box(x, y, x, y + 2 + rng.randint(0, 4), RUST_DARK)
            dot(x, y + 1, RUST)
            dot(x + way, y + 1, RUST_DARK)
for x, y, long in ((94, 44, 6), (107, 71, 7), (107, 141, 8), (94, 144, 5)):
    box(x, y, x + 1, y + long, RUST_DARK)
    box(x, y + 1, x, y + long - 2, RUST)
box(99, 82, 103, 83, CLEAR) # one rung has been stood on too often
box(99, 80, 103, 83, WOOD_WET, (CLEAR,))
box(99, 83, 103, 84, STEEL)
box(99, 84, 103, 84, STEEL_DARK)

# --- pipe of the tap (scenes/roof.tscn puts the tap itself here) ----------------
box(100, 98, 102, 104, STEEL_DEEP)
box(100, 102, 111, 104, STEEL_DARK)
box(100, 102, 111, 102, STEEL)
box(110, 104, 111, 105, STEEL_DEEP)
box(105, 100, 108, 100, RUST) # its handle
box(106, 101, 107, 101, RUST_DARK)
box(102, 103, 103, 104, RUST_DARK)

im.save("art/water_tank.png")
