"""Draws art/soldier_<look>_goggles.png: the green light of the night goggles, laid over the soldiers of the _night sheets, picture by
picture. It is found by the glass at the end of the tube, so pictures with the goggles up get none. Run it again after any
change to the _night sheets, also after soldier_heads.py.
"""
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parent.parent / "art"
LOOKS = ["conner", "james"]
WIDE, HIGH, COLUMNS = 128, 140, 12
GLASS, BELOW = (150, 158, 146), 90
# From the upper left pixel of the glass: colors by [x, y]. First the end of the tube, then what falls on the mask.
CORE, GREEN, DIM, FAINT = (214, 255, 206), (96, 255, 122), (38, 148, 62), (14, 66, 32)
GLOW = {
    (0, 0): GREEN, (1, 0): CORE, (0, 1): GREEN, (1, 1): GREEN, (0, 2): DIM, (1, 2): DIM, (-1, 0): FAINT, (-1, 1): FAINT,
    (-6, 4): GREEN, (-5, 4): CORE, (-6, 5): DIM, (-5, 5): GREEN,
    (-6, 3): FAINT, (-5, 3): DIM, (-7, 4): DIM, (-7, 5): FAINT, (-4, 4): FAINT, (-4, 5): FAINT, (-6, 6): FAINT, (-5, 6): FAINT,
    (-8, 4): FAINT, (-4, 3): FAINT,
}


def glass_of(cell):
    """Where the glass is: four pale pixels above two darker ones, or None."""
    tone = cell[..., :3].astype(int)
    pale = (np.abs(tone - GLASS).max(-1) < 4) & (cell[..., 3] > 128)
    below = (np.abs(tone.mean(-1) - BELOW) < 6) & (cell[..., 3] > 128)
    fits = pale[:-2, :-1] & pale[:-2, 1:] & pale[1:-1, :-1] & pale[1:-1, 1:] & below[2:, :-1] & below[2:, 1:]
    y, x = np.nonzero(fits)
    found = [(a, b) for a, b in zip(x, y) if a >= 8 and b >= 3]
    return min(found, key=lambda at: at[1]) if found else None


def main():
    for look in LOOKS:
        night, day = [np.array(Image.open(ART / f"soldier_{look}{end}.png").convert("RGBA")) for end in ["_night", ""]]
        glow = np.zeros_like(night)
        lit = 0
        for i in range(glow.shape[0] // HIGH * COLUMNS):
            top, left = i // COLUMNS * HIGH, i % COLUMNS * WIDE
            here = np.s_[top:top + HIGH, left:left + WIDE]
            cell = night[here]
            if (cell == day[here]).all(): # the goggles are up
                continue
            at = glass_of(cell)
            if at is None:
                print(look, "no glass in picture", i)
                continue
            for (x, y), color in GLOW.items():
                if at[0] + x < WIDE and cell[at[1] + y, at[0] + x, 3] > 128:
                    glow[here][at[1] + y, at[0] + x] = (*color, 255)
            lit += 1
        Image.fromarray(glow).save(ART / f"soldier_{look}_goggles.png")
        print(look, lit, "pictures glow")


if __name__ == "__main__":
    main()
