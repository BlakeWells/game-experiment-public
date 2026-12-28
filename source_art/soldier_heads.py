"""Gives the soldiers one and the same head when they kneel, crawl or lie on the edge of a shaft: that of the picture in
which they stand, with the whole gas mask. The heads drawn with those poses had a gap between the face and the front of the
mask. On the night sheets the standing head has the goggles down, so they stay down in these poses; there those who are hit
get it too. Run it after mask_panes.py whenever these pictures are made anew, after checking AT. A second run changes nothing.
Then run goggle_glow.py.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path(__file__).resolve().parent.parent / "art"
SHEETS = ["conner", "conner_night", "james", "james_night"]
WIDE, HIGH, COLUMNS = 128, 140, 12
STANDS = 0
# How far his head is moved from where it is in STANDS: right, down.
AT = {
    117: (-3, 8), 118: (-3, 20), 119: (-4, 27), 120: (-5, 26), 121: (-5, 26), 122: (-5, 26), 123: (-5, 27), 124: (-7, 27),
    125: (-6, 26), 126: (-5, 26), 127: (-1, 28), 128: (-1, 28), 129: (-3, 28), 130: (-2, 28), 131: (-3, 28), 132: (-3, 28),
    133: (-3, 28), 134: (-3, 28), 135: (-3, 28), 136: (-5, 26), 137: (-5, 26),
    138: (-23, 2), 139: (-33, 2), 140: (-28, 2), 141: (-23, 2), 142: (-15, 2), 143: (-9, 2), 144: (-5, 2),
    207: (-19, 16), 288: (4, 27), 289: (26, 48),
    290: (37, 73), 291: (36, 72), 292: (35, 73), 293: (34, 74), 294: (33, 73), 295: (33, 72), 296: (34, 71), 297: (35, 71),
    298: (37, 73), 299: (37, 74), 300: (37, 73), 301: (36, 72),
}
HIT, ON_ALL_FOURS = range(138, 145), 289
# The first row of the gun, which is in front of his chin.
GUN = {
    117: 38, 118: 51, 119: 58, 120: 57, 121: 57, 122: 57, 123: 58, 124: 58, 125: 57, 126: 57, 127: 56, 128: 57, 129: 57,
    130: 57, 131: 57, 132: 57, 133: 56, 134: 56, 135: 56, 136: 56, 137: 56, 138: 33, 139: 33, 140: 33, 141: 33, 142: 33,
    143: 32, 144: 31,
}
# The magazine and the hand with it, held up in front of the mask: from this column and row on.
MAGAZINE = {132: (72, 49), 133: (76, 54), 134: (74, 49), 135: (71, 50)}
# In STANDS: the head with the lamp, and the neck below it.
LEFT, RIGHT, TOP, CHIN, NECK = 54, 82, 5, 31, 36
NAPE = 14
# The later kneeling pictures have a bluer black than all others.
BLACK, BLACKS = (18, 21, 26), [(11, 12, 21), (14, 21, 22)]


def give_head(cell, head, i):
    right, down = AT[i]
    row, column = np.mgrid[:HIGH, :WIDE]
    head = np.roll(head, (down, right), (0, 1))
    y, x = row - down, column - right
    behind = row >= GUN.get(i, HIGH)
    if i in MAGAZINE:
        behind |= (column >= MAGAZINE[i][0]) & (row >= MAGAZINE[i][1])
    if i in range(117, 138):
        for black in BLACKS:
            cell[(cell[..., :3] == black).all(-1) & (cell[..., 3] > 0), :3] = BLACK
    old = (y >= TOP - 3) & (y < CHIN) & (x >= LEFT - 3) & (x < RIGHT + 4)
    if i >= ON_ALL_FOURS:
        old &= x >= LEFT + NAPE # further back is his collar
    else:
        old &= (y < CHIN - 5) | (x >= LEFT + NAPE) | (x >= LEFT + 4) & (y < CHIN - 3)
    if i == 207:
        old &= column < 60 # the rope
    cell[old & ~behind] = 0
    solid = head[..., 3] > 128
    new = solid & (y >= TOP) & (y < CHIN) & (x >= LEFT) & (x <= RIGHT)
    neck = solid & (y >= CHIN) & (y < NECK) & (x > LEFT + 3) & (x < LEFT + 18) & (cell[..., 3] < 128) & (i < ON_ALL_FOURS)
    put = (new | neck) & ~behind
    cell[put] = head[put]
    label, count = ndimage.label(cell[..., 3] < 128) # pinholes left at the nape
    small = np.isin(label, 1 + np.nonzero(np.bincount(label.ravel(), minlength=count + 1)[1:] <= 8)[0])
    cell[small & (y >= TOP) & (y < NECK) & (x >= LEFT - 3) & (x <= RIGHT)] = (*BLACK, 255)


def main():
    for name in SHEETS:
        path = ART / f"soldier_{name}.png"
        sheet = np.array(Image.open(path).convert("RGBA"))
        before = sheet.copy()
        def cell(i):
            top, left = i // COLUMNS * HIGH, i % COLUMNS * WIDE
            return sheet[top:top + HIGH, left:left + WIDE]
        for i in AT:
            if i not in HIT or name.endswith("night"):
                give_head(cell(i), cell(STANDS), i)
        changed = int((sheet != before).any(-1).sum())
        if changed:
            Image.fromarray(sheet).save(path)
        print(name, changed, "pixels changed")


if __name__ == "__main__":
    main()
