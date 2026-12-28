"""Closes the holes in the soldiers' heads: when the kneeling and crawling pictures were cut out, the pale panes of the gas
mask, the lamp on the helmet and bits of the filter went with the background, so one saw the wall through them. Also gives
those pictures the panes of the standing ones, which some had in grey. Run it again after making these pictures anew; a
second run changes nothing. soldier_heads.py comes after it. `mask_panes.py check` only counts the holes.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ART = Path(__file__).resolve().parent.parent / "art"
SHEETS = ["conner", "conner_night", "james", "james_night"]
WIDE, HIGH, COLUMNS = 128, 140, 12
KNEELS, HIT, ROPE, CRAWLS = range(117, 138), range(138, 145), [207], range(288, 302)
ON_ALL_FOURS = 290
# As in the standing pictures.
PANE, FILTER, RUBBER = (150, 158, 146), (58, 61, 64), (18, 21, 26)
# Rows with the glass of the lamp, its housing, the panes and the filter, counted from the top of the lamp on the helmet.
GLASS, HOUSING, PANES, BELOW = (1, 4), (0, 7), (13, 18), (18, 26)
LAMP_WIDE, NAPE_WIDE = 7, 9
HEAD_WIDE = 26


def head_of(i, solid):
    """Left edge and top of the box with the head, whose top is that of the lamp."""
    if i in ROPE:
        return 34, 22
    top = np.nonzero(solid.any(1))[0].min()
    if i >= ON_ALL_FOURS: # his back is higher than his head
        furthest = np.nonzero(solid.any(0))[0].max()
        top = np.nonzero(solid[:, furthest - 11:].any(1))[0].min()
    right = np.nonzero(solid[top:top + 5].any(0))[0].max()
    return right - HEAD_WIDE + 1, top


def holes(solid):
    """Empty pixels with nothing but him around them, and those where the rim has a gap."""
    empty = ~solid
    label, _ = ndimage.label(empty)
    outside = np.unique(np.r_[label[0], label[-1], label[:, 0], label[:, -1]])
    inside = empty & ~np.isin(label, outside)
    def near(axis, steps, way):
        return np.any([np.roll(solid, way * k, axis) for k in range(1, steps + 1)], 0)
    return inside, empty & ~inside & near(1, 3, 1) & near(1, 3, -1) & near(0, 4, 1) & near(0, 4, -1)


def mend(cell, i, change=True):
    solid = cell[..., 3] > 128
    if not solid.any():
        return 0
    left, top = head_of(i, solid)
    row, column = np.mgrid[:HIGH, :WIDE]
    row = row - top
    face = (column >= left) & (column < left + HEAD_WIDE)
    snout = face & (column >= left + NAPE_WIDE)
    lamp = face & (column >= left + HEAD_WIDE - LAMP_WIDE)
    def rows(which):
        return (row >= which[0]) & (row < which[1])
    pale = lamp & rows(GLASS) | face & rows(PANES)
    closed, open_ = holes(solid)
    gone = (closed | open_) & (lamp & rows(HOUSING) | face & rows(PANES) | snout & rows(BELOW))
    if change:
        cell[gone] = (*RUBBER, 255)
        cell[gone & closed & snout & rows(BELOW)] = (*FILTER, 255)
        cell[gone & pale] = (*PANE, 255)
        if i in KNEELS or i in CRAWLS: # what is left of them in grey
            tone = cell[..., :3].astype(int)
            grey = (tone.min(-1) > 92) & (tone.max(-1) - tone.min(-1) < 18) & pale & (cell[..., 3] > 128)
            cell[grey & (ndimage.convolve(grey.astype(int), [[0, 1, 0], [1, 0, 1], [0, 1, 0]]) > 1), :3] = PANE
    return int(gone.sum())


if __name__ == "__main__":
    only_looks = sys.argv[1:] == ["check"]
    for name in SHEETS:
        file = ART / f"soldier_{name}.png"
        sheet = np.array(Image.open(file).convert("RGBA"))
        found = {}
        for i in [*KNEELS, *HIT, *ROPE, *CRAWLS]:
            y, x = i // COLUMNS * HIGH, i % COLUMNS * WIDE
            count = mend(sheet[y:y + HIGH, x:x + WIDE], i, not only_looks)
            if count:
                found[i] = count
        print(name, found or "no holes")
        if found and not only_looks:
            Image.fromarray(sheet).save(file)
