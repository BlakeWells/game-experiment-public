"""The tool belt on every pose, drawn from what is there, and the pictures of it and of the military duffel bag in the bag and on
the floor: python3 source_art/belt_and_duffel.py
The belt lies where the trousers begin, in front of whatever hangs over them, for the man and the woman. The duffel bag on the
back is drawn by police_pack.py."""
from pathlib import Path

import numpy as np
from PIL import Image

C = Path(__file__).resolve().parent.parent / "art/clothes"
W, H = 100, 140
OLIVE = {"line": (47, 50, 36), "dark": (66, 71, 48), "plain": (86, 92, 62), "light": (106, 112, 77), "band": (54, 58, 41)}
LEATHER = {"line": (52, 37, 27), "plain": (104, 71, 44), "light": (134, 94, 60), "steel": (158, 160, 156)}


def sheet(name):
    return np.array(Image.open(C / (name + ".png")).convert("RGBA"))


def save(pixels, name):
    Image.fromarray(pixels).save(C / (name + ".png"))


def belt(legs, chest):
    """A straight line along the hem of what is worn above the trousers, but behind bare hands."""
    bare = skin(chest)
    legs, cloth = legs[..., 3] > 0, (chest[..., 3] > 0) & ~bare
    out = np.zeros((H, W, 4), np.uint8)
    met = [(x, y) for x in range(W) for y in range(1, H) if cloth[y - 1, x] and not cloth[y:y + 3, x].any() and legs[y:y + 3, x].all() and not bare[y:y + 3, x].any()]
    if len(met) < 6:
        return out
    xs, ys = (np.array(a) for a in zip(*met))
    near = abs(ys - np.median(ys)) <= 6
    xs, ys = xs[near], ys[near]
    if len(xs) < 6:
        return out
    slope, start = np.polyfit(xs, ys, 1)
    body = legs | cloth
    for x in range(xs.min() - 1, xs.max() + 2):
        y = round(slope * x + start) - 1
        for down, tone in enumerate(("light", "plain", "line")):
            if 0 <= x < W and 0 <= y + down < H and body[y + down, x] and not bare[y + down, x]:
                out[y + down, x] = (*LEATHER[tone], 255)
    return out


def skin(cell):
    r, g, b = (cell[..., i].astype(int) for i in range(3))
    return (cell[..., 3] > 0) & (r > 130) & (r > g + 25) & (g > b)


def cells(shape):
    for y in range(0, shape[0], H):
        for x in range(0, shape[1], W):
            yield slice(y, y + H), slice(x, x + W)


def pictures():
    """In the bag and on the floor."""
    big = np.zeros((26, 38, 4), np.uint8)
    for y in range(26):
        for x in range(38):
            u, v = (x - 18.5) / 18.5, (y - 16) / 9.5
            if abs(u) ** 3.4 + abs(v) ** 2.6 <= 1:
                inside = abs((abs(x - 18.5) + 1) / 18.5) ** 3.4 + abs((abs(y - 16) + 1) / 9.5) ** 2.6 <= 1
                tone = "line" if not inside else "light" if v < -0.45 else "dark" if v > 0.4 else "plain"
                big[y, x] = (*OLIVE["band" if inside and 0.42 < abs(u) < 0.56 else tone], 255)
            elif abs(((x - 18.5) / 9.5) ** 2 + ((y - 9) / 7.5) ** 2 - 1) < 0.27 and y < 9:
                big[y, x] = (*OLIVE["band"], 255)
    save(big, "icon_duffel")
    save(big[7:], "floor_duffel")
    roll = np.zeros((20, 34, 4), np.uint8)
    roll[6:11, 1:33] = (*LEATHER["plain"], 255)
    roll[6, 1:33] = (*LEATHER["light"], 255)
    roll[10, 1:33] = (*LEATHER["line"], 255)
    roll[5:12, 14:20] = (*LEATHER["steel"], 255)
    roll[7:10, 16:18] = (*LEATHER["line"], 255)
    for x in (4, 24):
        roll[10:18, x:x + 6] = (*LEATHER["plain"], 255)
        roll[10:18, x] = (*LEATHER["light"], 255)
        roll[17, x:x + 6] = roll[10:18, x + 5] = (*LEATHER["line"], 255)
    save(roll, "icon_tool_belt")
    save(roll[5:], "floor_tool_belt")


if __name__ == "__main__":
    for of in ("", "w_"):
        legs, chest = sheet(of + "slacks"), sheet(of + "tee_white")
        belts = np.zeros_like(legs)
        for part in cells(legs.shape):
            belts[part] = belt(legs[part], chest[part])
        save(belts, of + "tool_belt")
    pictures()
